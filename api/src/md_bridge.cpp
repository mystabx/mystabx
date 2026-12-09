#include "md_bridge.hpp"

#include <cctype>
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <chrono>
#include <iostream>
#include <random>
#include <sstream>
#include <stdexcept>
#include <unordered_map>
#include <vector>

#include <fcntl.h>
#include <signal.h>
#include <sys/wait.h>
#include <unistd.h>

namespace mystabx::md {
namespace {

std::string IsoNowShanghai() {
  using clock = std::chrono::system_clock;
  const auto now = clock::now();
  const auto ms = std::chrono::duration_cast<std::chrono::milliseconds>(
                      now.time_since_epoch()) %
                  1000;
  std::time_t t = clock::to_time_t(now);
  std::tm tm{};
#if defined(__APPLE__) || defined(__linux__)
  localtime_r(&t, &tm);  // machine local = Asia/Shanghai on this host
#else
  tm = *std::localtime(&t);
#endif
  char buf[64];
  std::snprintf(buf, sizeof(buf), "%04d-%02d-%02dT%02d:%02d:%02d.%03lld%+03d:00",
                tm.tm_year + 1900, tm.tm_mon + 1, tm.tm_mday, tm.tm_hour,
                tm.tm_min, tm.tm_sec, static_cast<long long>(ms.count()),
                static_cast<int>(tm.tm_gmtoff / 3600));
  return buf;
}

double SeedMid(const std::string& inst) {
  if (!inst.empty() && (inst[0] == 'c' || inst[0] == 'C') && inst.size() >= 2 &&
      std::isdigit(static_cast<unsigned char>(inst[1]))) {
    return 2380.0;
  }
  return 1000.0 + static_cast<double>(std::hash<std::string>{}(inst) % 500);
}

double RoundTick(double price, double tick) {
  if (tick <= 0) {
    return std::round(price * 100.0) / 100.0;
  }
  return std::round(price / tick) * tick;
}

bool CanAttemptCtp(const Settings& s) {
  return s.ctp_assets_ready() && s.md_feed_bin.has_value() && !s.user_id.empty() &&
         !s.password.empty();
}

}  // namespace

MdBridge::MdBridge(TickBus& bus) : bus_(bus) {}

MdBridge::~MdBridge() { stop(); }

void MdBridge::start() {
  std::lock_guard<std::mutex> lock(mu_);
  if (started_) {
    return;
  }
  // Resolve repo root: executable lives under build/api/ → parents to repo.
  std::filesystem::path root = std::filesystem::current_path();
  // Prefer walking up from CWD looking for deploy/config.
  for (int i = 0; i < 6; ++i) {
    if (std::filesystem::is_directory(root / "deploy/config")) {
      break;
    }
    if (!root.has_parent_path() || root == root.root_path()) {
      break;
    }
    root = root.parent_path();
  }
  settings_ = LoadSettings(root);
  instruments_ = ParseInstList("", settings_.default_inst);
  instruments_.insert(settings_.corn_main);

  if (CanAttemptCtp(settings_)) {
    try {
      start_ctp_locked(instruments_);
    } catch (const std::exception& ex) {
      note_ = std::string("CTP attempt failed (") + ex.what() +
              "); falling back to mock";
      std::cerr << "[server_api] " << note_ << "\n";
      start_mock_locked(instruments_);
    }
  } else {
    std::vector<std::string> reasons;
    if (!settings_.ctp_frameworks_present) {
      reasons.push_back("CTP frameworks/.so missing");
    }
    if (!settings_.hongyuan_local_present) {
      reasons.push_back("hongyuan.local.toml missing");
    }
    if (settings_.ctp_assets_ready() && !settings_.md_feed_bin) {
      reasons.push_back("mystabx-md-feed not built");
    }
    if (settings_.ctp_assets_ready() &&
        (settings_.user_id.empty() || settings_.password.empty())) {
      reasons.push_back("CTP credentials empty");
    }
    std::ostringstream oss;
    oss << "mock ticks (";
    if (reasons.empty()) {
      oss << "default";
    } else {
      for (size_t i = 0; i < reasons.size(); ++i) {
        if (i) {
          oss << "; ";
        }
        oss << reasons[i];
      }
    }
    oss << ")";
    note_ = oss.str();
    start_mock_locked(instruments_);
    std::cerr << "[server_api] md feed: " << note_ << "\n";
  }
  started_ = true;
}

void MdBridge::stop() {
  stop_.store(true);
  if (child_pid_ > 0) {
    kill(child_pid_, SIGTERM);
    int status = 0;
    waitpid(child_pid_, &status, 0);
    child_pid_ = -1;
  }
  if (child_stdout_fd_ >= 0) {
    close(child_stdout_fd_);
    child_stdout_fd_ = -1;
  }
  if (worker_.joinable()) {
    worker_.join();
  }
  std::lock_guard<std::mutex> lock(mu_);
  started_ = false;
}

void MdBridge::ensure_instruments(
    const std::unordered_set<std::string>& instruments) {
  std::lock_guard<std::mutex> lock(mu_);
  for (const auto& inst : instruments) {
    if (!inst.empty()) {
      instruments_.insert(inst);
    }
  }
}

std::string MdBridge::mode() const {
  std::lock_guard<std::mutex> lock(mu_);
  return mode_;
}

std::string MdBridge::note() const {
  std::lock_guard<std::mutex> lock(mu_);
  return note_;
}

std::string MdBridge::trading_env() const {
  std::lock_guard<std::mutex> lock(mu_);
  // Mock feed is always simulation data; CTP uses hongyuan env_mode / trading_env.
  if (mode_ != "ctp") {
    return "sim";
  }
  return settings_.trading_env();
}

Json::Value MdBridge::status_json() const {
  std::lock_guard<std::mutex> lock(mu_);
  Json::Value j(Json::objectValue);
  j["mode"] = mode_;
  j["note"] = note_;
  j["corn_main"] = settings_.corn_main;
  j["default_inst"] = settings_.default_inst;
  j["ctp_frameworks"] = settings_.ctp_frameworks_present;
  j["hongyuan_local"] = settings_.hongyuan_local_present;
  j["md_feed_bin"] = settings_.md_feed_bin.has_value();
  j["env_mode"] = settings_.env_mode;
  j["trading_env"] = (mode_ != "ctp") ? "sim" : settings_.trading_env();
  j["subscribers"] = bus_.subscriber_count();
  return j;
}

void MdBridge::start_mock_locked(
    const std::unordered_set<std::string>& instruments) {
  mode_ = "mock";
  instruments_ = instruments;
  stop_.store(false);
  worker_ = std::thread([this] { mock_loop(); });
}

void MdBridge::start_ctp_locked(
    const std::unordered_set<std::string>& instruments) {
  if (!settings_.md_feed_bin) {
    throw std::runtime_error("mystabx-md-feed binary not found");
  }
  std::error_code ec;
  std::filesystem::create_directories(settings_.flow_dir, ec);

  int pipefd[2];
  if (pipe(pipefd) != 0) {
    throw std::runtime_error("pipe() failed");
  }

  std::string inst_arg;
  {
    bool first = true;
    for (const auto& i : instruments) {
      if (!first) {
        inst_arg.push_back(',');
      }
      first = false;
      inst_arg += i;
    }
  }

  const pid_t pid = fork();
  if (pid < 0) {
    close(pipefd[0]);
    close(pipefd[1]);
    throw std::runtime_error("fork() failed");
  }
  if (pid == 0) {
    // Child: md-feed → stdout to pipe.
    close(pipefd[0]);
    dup2(pipefd[1], STDOUT_FILENO);
    close(pipefd[1]);

    setenv("MYSTABX_CTP_USER", settings_.user_id.c_str(), 1);
    setenv("MYSTABX_CTP_PASSWORD", settings_.password.c_str(), 1);
    const auto fw_dir =
        settings_.repo_root / "third_party/ctp/macos-universal/lib";
    if (std::filesystem::is_directory(fw_dir)) {
      const char* prev = getenv("DYLD_FRAMEWORK_PATH");
      std::string path = fw_dir.string();
      if (prev && prev[0]) {
        path = path + ":" + prev;
      }
      setenv("DYLD_FRAMEWORK_PATH", path.c_str(), 1);
    }

    const std::string bin = settings_.md_feed_bin->string();
    const std::string front = settings_.md_front;
    const std::string broker = settings_.broker_id;
    const std::string flow = settings_.flow_dir.string();
    execl(bin.c_str(), bin.c_str(), "--front", front.c_str(), "--broker",
          broker.c_str(), "--flow", flow.c_str(), "--inst", inst_arg.c_str(),
          static_cast<char*>(nullptr));
    _exit(127);
  }

  close(pipefd[1]);
  child_pid_ = pid;
  child_stdout_fd_ = pipefd[0];
  mode_ = "ctp";
  note_ = "CTP MdApi via mystabx-md-feed (process pipe)";
  instruments_ = instruments;
  stop_.store(false);
  std::cerr << "[server_api] md feed: CTP (mystabx-md-feed)\n";
  worker_ = std::thread([this] { ctp_reader_loop(); });
}

void MdBridge::mock_loop() {
  std::unordered_map<std::string, double> mid;
  {
    std::lock_guard<std::mutex> lock(mu_);
    for (const auto& inst : instruments_) {
      mid[inst] = SeedMid(inst);
    }
  }
  std::mt19937 rng{std::random_device{}()};
  std::uniform_real_distribution<double> walk(-0.8, 0.8);
  const auto t0 = std::chrono::steady_clock::now();
  while (!stop_.load()) {
    const auto elapsed =
        std::chrono::duration<double>(std::chrono::steady_clock::now() - t0)
            .count();
    std::unordered_set<std::string> snap;
    {
      std::lock_guard<std::mutex> lock(mu_);
      snap = instruments_;
    }
    for (const auto& inst : snap) {
      if (!mid.count(inst)) {
        mid[inst] = SeedMid(inst);
      }
      double m = mid[inst];
      m += walk(rng) + 0.15 * std::sin(elapsed / 3.0);
      if (m < 1.0) {
        m = 1.0;
      }
      mid[inst] = m;
      const double tick_sz = 1.0;
      const double last = RoundTick(m, tick_sz);
      const int vol = static_cast<int>(10000 + elapsed * 7 + (rng() % 21));
      Json::Value tick(Json::objectValue);
      tick["inst"] = inst;
      tick["last"] = last;
      tick["vol"] = vol;
      for (int i = 1; i <= 5; ++i) {
        tick["bid" + std::to_string(i)] = RoundTick(last - tick_sz * i, tick_sz);
        tick["ask" + std::to_string(i)] = RoundTick(last + tick_sz * i, tick_sz);
        tick["bidVol" + std::to_string(i)] = static_cast<int>((rng() % 40) + i);
        tick["askVol" + std::to_string(i)] = static_cast<int>((rng() % 40) + i);
      }
      tick["ts"] = IsoNowShanghai();
      tick["source"] = "mock";
      bus_.publish(std::move(tick));
    }
    for (int i = 0; i < 6 && !stop_.load(); ++i) {
      std::this_thread::sleep_for(std::chrono::milliseconds(100));
    }
  }
}

void MdBridge::ctp_reader_loop() {
  std::string buf;
  char tmp[4096];
  while (!stop_.load() && child_stdout_fd_ >= 0) {
    const ssize_t n = read(child_stdout_fd_, tmp, sizeof(tmp));
    if (n < 0) {
      if (errno == EINTR) {
        continue;
      }
      break;
    }
    if (n == 0) {
      break;
    }
    buf.append(tmp, static_cast<size_t>(n));
    size_t pos;
    while ((pos = buf.find('\n')) != std::string::npos) {
      std::string line = buf.substr(0, pos);
      buf.erase(0, pos + 1);
      while (!line.empty() && (line.back() == '\r' || line.back() == ' ')) {
        line.pop_back();
      }
      if (line.empty()) {
        continue;
      }
      Json::Value tick;
      JSONCPP_STRING errs;
      Json::CharReaderBuilder b;
      std::unique_ptr<Json::CharReader> reader(b.newCharReader());
      if (!reader->parse(line.data(), line.data() + line.size(), &tick, &errs) ||
          !tick.isObject()) {
        continue;
      }
      if (!tick.isMember("source")) {
        tick["source"] = "ctp";
      }
      if (!tick.isMember("ts")) {
        tick["ts"] = IsoNowShanghai();
      }
      bus_.publish(std::move(tick));
    }
  }
  if (!stop_.load()) {
    std::cerr << "[server_api] md-feed pipe closed\n";
  }
}

}  // namespace mystabx::md

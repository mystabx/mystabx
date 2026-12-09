#include "md_bridge.hpp"

#include <algorithm>
#include <cctype>
#include <cerrno>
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
#include <spawn.h>
#include <sys/wait.h>
#include <unistd.h>

extern char** environ;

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
  std::unique_lock<std::mutex> lock(mu_);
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
    started_ = true;
    lock.unlock();
    std::string err;
    if (!spawn_ctp_child(&err)) {
      std::lock_guard<std::mutex> guard(mu_);
      note_ = std::string("CTP attempt failed (") + err +
              "); falling back to mock";
      std::cerr << "[server_api] " << note_ << "\n";
      start_mock_locked(instruments_);
      return;
    }
    stop_.store(false);
    worker_ = std::thread([this] { ctp_supervisor(); });
    return;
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
  pid_t pid = -1;
  {
    std::lock_guard<std::mutex> lock(mu_);
    pid = child_pid_;
  }
  if (pid > 0) {
    kill(pid, SIGTERM);
  }
  if (worker_.joinable()) {
    worker_.join();
  }
  reap_child();
  std::lock_guard<std::mutex> lock(mu_);
  started_ = false;
}

void MdBridge::ensure_instruments(
    const std::unordered_set<std::string>& instruments) {
  std::vector<std::string> fresh;
  {
    std::lock_guard<std::mutex> lock(mu_);
    for (const auto& inst : instruments) {
      if (inst.empty()) {
        continue;
      }
      if (instruments_.insert(inst).second) {
        fresh.push_back(inst);
      }
    }
  }
  for (const auto& inst : fresh) {
    write_subscribe(inst);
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

bool MdBridge::spawn_ctp_child(std::string* err) {
  Settings settings;
  std::unordered_set<std::string> spawned;
  {
    std::lock_guard<std::mutex> lock(mu_);
    settings = settings_;
    spawned = instruments_;
  }
  if (!settings.md_feed_bin) {
    if (err) {
      *err = "mystabx-md-feed binary not found";
    }
    return false;
  }
  std::error_code ec;
  std::filesystem::create_directories(settings.flow_dir, ec);

  std::string inst_arg;
  {
    bool first = true;
    for (const auto& i : spawned) {
      if (!first) {
        inst_arg.push_back(',');
      }
      first = false;
      inst_arg += i;
    }
  }
  if (inst_arg.empty()) {
    inst_arg = settings.default_inst.empty() ? settings.corn_main
                                              : settings.default_inst;
  }

  int out_pipe[2];
  int in_pipe[2];
  if (pipe(out_pipe) != 0 || pipe(in_pipe) != 0) {
    if (err) {
      *err = "pipe() failed";
    }
    return false;
  }

  posix_spawn_file_actions_t actions;
  posix_spawn_file_actions_init(&actions);
  posix_spawn_file_actions_adddup2(&actions, out_pipe[1], STDOUT_FILENO);
  posix_spawn_file_actions_adddup2(&actions, in_pipe[0], STDIN_FILENO);
  posix_spawn_file_actions_addclose(&actions, out_pipe[0]);
  posix_spawn_file_actions_addclose(&actions, out_pipe[1]);
  posix_spawn_file_actions_addclose(&actions, in_pipe[0]);
  posix_spawn_file_actions_addclose(&actions, in_pipe[1]);

  const std::string bin = settings.md_feed_bin->string();
  const std::string front = settings.md_front;
  const std::string broker = settings.broker_id;
  const std::string flow = settings.flow_dir.string();
  std::vector<std::string> argv_store = {
      bin, "--front", front, "--broker", broker, "--flow", flow, "--inst", inst_arg};
  std::vector<char*> argv;
  argv.reserve(argv_store.size() + 1);
  for (auto& s : argv_store) {
    argv.push_back(s.data());
  }
  argv.push_back(nullptr);

  std::string dyld;
  const auto fw_dir = settings.repo_root / "third_party/ctp/macos-universal/lib";
  if (std::filesystem::is_directory(fw_dir)) {
    dyld = fw_dir.string();
    if (const char* prev = std::getenv("DYLD_FRAMEWORK_PATH")) {
      if (prev[0]) {
        dyld += ":";
        dyld += prev;
      }
    }
  }

  std::vector<std::string> env_store;
  if (environ) {
    for (char** e = environ; *e; ++e) {
      const std::string line(*e);
      if (line.rfind("MYSTABX_CTP_USER=", 0) == 0 ||
          line.rfind("MYSTABX_CTP_PASSWORD=", 0) == 0 ||
          line.rfind("DYLD_FRAMEWORK_PATH=", 0) == 0) {
        continue;
      }
      env_store.push_back(line);
    }
  }
  env_store.push_back("MYSTABX_CTP_USER=" + settings.user_id);
  env_store.push_back("MYSTABX_CTP_PASSWORD=" + settings.password);
  if (!dyld.empty()) {
    env_store.push_back("DYLD_FRAMEWORK_PATH=" + dyld);
  }
  std::vector<char*> envp;
  envp.reserve(env_store.size() + 1);
  for (auto& s : env_store) {
    envp.push_back(s.data());
  }
  envp.push_back(nullptr);

  pid_t pid = -1;
  const int rc =
      posix_spawn(&pid, bin.c_str(), &actions, nullptr, argv.data(), envp.data());
  posix_spawn_file_actions_destroy(&actions);
  close(out_pipe[1]);
  close(in_pipe[0]);
  if (rc != 0) {
    close(out_pipe[0]);
    close(in_pipe[1]);
    if (err) {
      *err = std::strerror(rc);
    }
    return false;
  }

  {
    std::lock_guard<std::mutex> lock(mu_);
    if (child_pid_ > 0 && child_pid_ != pid) {
      kill(child_pid_, SIGTERM);
    }
    child_pid_ = pid;
    child_stdout_fd_ = out_pipe[0];
    child_stdin_fd_ = in_pipe[1];
    mode_ = "ctp";
    note_ = "CTP MdApi via mystabx-md-feed (process pipe)";
  }
  std::cerr << "[server_api] md feed: CTP (mystabx-md-feed)\n";

  std::vector<std::string> extra;
  {
    std::lock_guard<std::mutex> lock(mu_);
    for (const auto& inst : instruments_) {
      if (!spawned.count(inst)) {
        extra.push_back(inst);
      }
    }
  }
  for (const auto& inst : extra) {
    write_subscribe(inst);
  }
  return true;
}

void MdBridge::reap_child() {
  int out_fd = -1;
  int in_fd = -1;
  pid_t pid = -1;
  {
    std::lock_guard<std::mutex> lock(mu_);
    out_fd = child_stdout_fd_;
    in_fd = child_stdin_fd_;
    pid = child_pid_;
    child_stdout_fd_ = -1;
    child_stdin_fd_ = -1;
    child_pid_ = -1;
  }
  if (in_fd >= 0) {
    close(in_fd);
  }
  if (out_fd >= 0) {
    close(out_fd);
  }
  if (pid <= 0) {
    return;
  }
  kill(pid, SIGTERM);
  for (int i = 0; i < 20; ++i) {
    int status = 0;
    const pid_t got = waitpid(pid, &status, WNOHANG);
    if (got == pid || (got < 0 && errno != EINTR)) {
      return;
    }
    std::this_thread::sleep_for(std::chrono::milliseconds(50));
  }
  kill(pid, SIGKILL);
  int status = 0;
  waitpid(pid, &status, 0);
}

void MdBridge::write_subscribe(const std::string& inst) {
  if (inst.empty()) {
    return;
  }
  int fd = -1;
  {
    std::lock_guard<std::mutex> lock(mu_);
    fd = child_stdin_fd_;
  }
  if (fd < 0) {
    return;
  }
  const std::string line = "sub " + inst + "\n";
  std::lock_guard<std::mutex> write_lock(write_mu_);
  const char* p = line.data();
  std::size_t n = line.size();
  while (n > 0) {
    const ssize_t w = ::write(fd, p, n);
    if (w < 0) {
      if (errno == EINTR) {
        continue;
      }
      return;
    }
    p += w;
    n -= static_cast<std::size_t>(w);
  }
}

void MdBridge::ctp_supervisor() {
  int fails = 0;
  while (!stop_.load()) {
    const bool got = ctp_reader_loop();
    if (got) {
      fails = 0;
    }
    reap_child();
    if (stop_.load()) {
      break;
    }
    ++fails;
    if (fails >= 5) {
      std::lock_guard<std::mutex> lock(mu_);
      note_ = "md-feed exited repeatedly; CTP feed stopped";
      std::cerr << "[server_api] " << note_ << "\n";
      break;
    }
    const int slices = std::min(16, 1 << fails) * 10;
    for (int i = 0; i < slices && !stop_.load(); ++i) {
      std::this_thread::sleep_for(std::chrono::milliseconds(100));
    }
    if (stop_.load()) {
      break;
    }
    std::string err;
    if (!spawn_ctp_child(&err)) {
      std::lock_guard<std::mutex> lock(mu_);
      note_ = "CTP restart failed (" + err + ")";
      std::cerr << "[server_api] " << note_ << "\n";
    }
  }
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
      const double seed = SeedMid(inst);
      tick["open"] = seed;
      tick["high"] = std::max(seed, last);
      tick["low"] = std::min(seed, last);
      tick["preSettle"] = seed;
      tick["preClose"] = seed;
      tick["settle"] = seed;
      tick["limitUp"] = RoundTick(seed * 1.08, tick_sz);
      tick["limitDown"] = RoundTick(seed * 0.92, tick_sz);
      tick["oi"] = 120000;
      tick["ts"] = IsoNowShanghai();
      tick["source"] = "mock";
      bus_.publish(std::move(tick));
    }
    for (int i = 0; i < 6 && !stop_.load(); ++i) {
      std::this_thread::sleep_for(std::chrono::milliseconds(100));
    }
  }
}

bool MdBridge::ctp_reader_loop() {
  int fd = -1;
  {
    std::lock_guard<std::mutex> lock(mu_);
    fd = child_stdout_fd_;
  }
  std::string buf;
  char tmp[4096];
  bool got = false;
  while (!stop_.load() && fd >= 0) {
    const ssize_t n = ::read(fd, tmp, sizeof(tmp));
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
      got = true;
    }
  }
  if (!stop_.load()) {
    std::cerr << "[server_api] md-feed pipe closed\n";
  }
  return got;
}

}  // namespace mystabx::md

#include "md_history.hpp"

#include <drogon/drogon.h>

#include <json/json.h>

#include <algorithm>
#include <cctype>
#include <cerrno>
#include <csignal>
#include <condition_variable>
#include <cstring>
#include <deque>
#include <filesystem>
#include <functional>
#include <memory>
#include <mutex>
#include <sstream>
#include <stop_token>
#include <string>
#include <thread>
#include <utility>
#include <vector>

#include <spawn.h>
#include <sys/wait.h>
#include <unistd.h>

extern char** environ;

namespace mystabx::md {
namespace {

constexpr int kQueueCap = 4;
constexpr std::size_t kMaxBody = 32 * 1024 * 1024;

struct Job {
  drogon::HttpRequestPtr req;
  std::function<void(const drogon::HttpResponsePtr&)> cb;
};

bool SafeToken(const std::string& s, std::size_t max_len) {
  if (s.empty() || s.size() > max_len) {
    return false;
  }
  for (unsigned char c : s) {
    if (c < 0x20 || c == '"' || c == '\\' || c == ' ' || c == '\'' || c == ';') {
      return false;
    }
  }
  return true;
}

bool DigitsOnly(const std::string& s) {
  if (s.empty() || s.size() > 8) {
    return false;
  }
  return std::all_of(s.begin(), s.end(), [](unsigned char c) {
    return std::isdigit(c) != 0;
  });
}

bool IsoDay(const std::string& s) {
  if (s.size() < 10) {
    return false;
  }
  const std::string day = s.substr(0, 10);
  for (size_t i = 0; i < day.size(); ++i) {
    if (i == 4 || i == 7) {
      if (day[i] != '-') {
        return false;
      }
    } else if (std::isdigit(static_cast<unsigned char>(day[i])) == 0) {
      return false;
    }
  }
  return true;
}

drogon::HttpResponsePtr JsonText(int status, std::string body) {
  auto resp = drogon::HttpResponse::newHttpResponse();
  resp->setStatusCode(static_cast<drogon::HttpStatusCode>(status));
  resp->setContentTypeCode(drogon::CT_APPLICATION_JSON);
  resp->addHeader("Cache-Control", "no-store");
  resp->setBody(std::move(body));
  return resp;
}

drogon::HttpResponsePtr JsonObj(int status, const Json::Value& j) {
  Json::StreamWriterBuilder b;
  b["indentation"] = "";
  b["emitUTF8"] = true;
  return JsonText(status, Json::writeString(b, j));
}

Json::Value Err(const char* code, const std::string& message) {
  Json::Value j(Json::objectValue);
  j["ok"] = false;
  j["error"] = code;
  j["message"] = message;
  j["bars"] = Json::Value(Json::arrayValue);
  j["next"] = Json::Value();
  return j;
}

int SpawnAndRead(const std::string& bin, const std::vector<std::string>& args,
                 const std::vector<std::string>& extra_env, std::string* out,
                 std::string* err) {
  int fds[2];
  if (pipe(fds) != 0) {
    if (err) {
      *err = "pipe failed";
    }
    return -1;
  }

  posix_spawn_file_actions_t actions;
  posix_spawn_file_actions_init(&actions);
  posix_spawn_file_actions_adddup2(&actions, fds[1], STDOUT_FILENO);
  posix_spawn_file_actions_addclose(&actions, fds[0]);
  posix_spawn_file_actions_addclose(&actions, fds[1]);

  std::vector<std::string> storage;
  storage.reserve(args.size() + 1);
  storage.push_back(bin);
  for (const auto& a : args) {
    storage.push_back(a);
  }
  std::vector<char*> argv;
  argv.reserve(storage.size() + 1);
  for (auto& s : storage) {
    argv.push_back(s.data());
  }
  argv.push_back(nullptr);

  std::vector<std::string> env_store;
  if (environ) {
    for (char** e = environ; *e; ++e) {
      const std::string line(*e);
      bool drop = false;
      for (const auto& extra : extra_env) {
        const auto eq = extra.find('=');
        if (eq != std::string::npos &&
            line.compare(0, eq + 1, extra, 0, eq + 1) == 0) {
          drop = true;
          break;
        }
      }
      if (!drop) {
        env_store.push_back(line);
      }
    }
  }
  for (const auto& extra : extra_env) {
    env_store.push_back(extra);
  }
  std::vector<char*> envp;
  envp.reserve(env_store.size() + 1);
  for (auto& s : env_store) {
    envp.push_back(s.data());
  }
  envp.push_back(nullptr);

  pid_t pid = -1;
  const int rc =
      posix_spawnp(&pid, bin.c_str(), &actions, nullptr, argv.data(), envp.data());
  posix_spawn_file_actions_destroy(&actions);
  close(fds[1]);
  if (rc != 0) {
    close(fds[0]);
    if (err) {
      *err = std::strerror(rc);
    }
    return -1;
  }

  std::string buf;
  char tmp[8192];
  bool overflow = false;
  while (true) {
    const ssize_t n = ::read(fds[0], tmp, sizeof(tmp));
    if (n < 0) {
      if (errno == EINTR) {
        continue;
      }
      break;
    }
    if (n == 0) {
      break;
    }
    if (buf.size() + static_cast<std::size_t>(n) > kMaxBody) {
      overflow = true;
      break;
    }
    buf.append(tmp, static_cast<std::size_t>(n));
  }
  close(fds[0]);
  if (overflow) {
    kill(pid, SIGKILL);
  }
  int status = 0;
  waitpid(pid, &status, 0);
  if (overflow) {
    if (err) {
      *err = "history payload too large";
    }
    return -1;
  }
  if (out) {
    *out = std::move(buf);
  }
  if (WIFEXITED(status)) {
    return WEXITSTATUS(status);
  }
  return -1;
}

bool ImportOk(const std::string& bin, const char* stmt) {
  std::string out;
  std::string err;
  const int code = SpawnAndRead(bin, {"-c", stmt}, {}, &out, &err);
  return code == 0;
}

std::string FindPython() {
  if (const char* env = std::getenv("MYSTABX_PYTHON")) {
    if (env[0] && ImportOk(env, "import pyarrow")) {
      return env;
    }
  }
  const char* candidates[] = {
      "python3",
      "/usr/bin/python3",
      "/opt/homebrew/bin/python3",
      "/opt/homebrew/opt/python@3.13/bin/python3.13",
      "/usr/local/bin/python3",
  };
  for (const char* bin : candidates) {
    if (ImportOk(bin, "import pyarrow")) {
      return bin;
    }
  }
  if (const char* env = std::getenv("MYSTABX_PYTHON")) {
    if (env[0]) {
      return env;
    }
  }
  return "python3";
}

std::filesystem::path FindRepo(std::filesystem::path hint) {
  if (!hint.empty() && std::filesystem::is_directory(hint / "api")) {
    return hint;
  }
  std::filesystem::path root = std::filesystem::current_path();
  for (int i = 0; i < 6; ++i) {
    if (std::filesystem::is_directory(root / "api" / "md")) {
      return root;
    }
    if (!root.has_parent_path() || root == root.root_path()) {
      break;
    }
    root = root.parent_path();
  }
  return hint.empty() ? std::filesystem::current_path() : hint;
}

class HistoryWorker {
 public:
  explicit HistoryWorker(std::filesystem::path repo)
      : repo_(FindRepo(std::move(repo))),
        worker_([this](std::stop_token st) { Loop(st); }) {}

  ~HistoryWorker() { Shutdown(); }

  void Shutdown() {
    std::deque<Job> leftover;
    {
      std::lock_guard<std::mutex> lock(mu_);
      if (stopped_) {
        return;
      }
      stopped_ = true;
      leftover.swap(queue_);
    }
    cv_.notify_all();
    worker_.request_stop();
    for (auto& job : leftover) {
      if (job.cb) {
        job.cb(JsonObj(503, Err("history_unavailable", "history worker stopping")));
      }
    }
    if (worker_.joinable()) {
      worker_.join();
    }
  }

  void Handle(const drogon::HttpRequestPtr& req,
              std::function<void(const drogon::HttpResponsePtr&)>&& cb) {
    {
      std::lock_guard<std::mutex> lock(mu_);
      if (stopped_) {
        cb(JsonObj(503, Err("history_unavailable", "history worker stopped")));
        return;
      }
      if (static_cast<int>(queue_.size()) >= kQueueCap) {
        cb(JsonObj(503, Err("history_busy", "history queue full")));
        return;
      }
      queue_.push_back(Job{req, std::move(cb)});
    }
    cv_.notify_one();
  }

 private:
  void Loop(std::stop_token st) {
    std::stop_callback wake(st, [this] { cv_.notify_all(); });
    while (!st.stop_requested()) {
      Job job;
      {
        std::unique_lock<std::mutex> lock(mu_);
        cv_.wait(lock, [&] { return st.stop_requested() || !queue_.empty(); });
        if (st.stop_requested() && queue_.empty()) {
          return;
        }
        if (queue_.empty()) {
          continue;
        }
        job = std::move(queue_.front());
        queue_.pop_front();
      }
      if (job.cb) {
        job.cb(Run(job.req));
      }
    }
  }

  drogon::HttpResponsePtr Run(const drogon::HttpRequestPtr& req) {
    const auto symbol = req->getParameter("symbol").empty()
                            ? req->getParameter("inst")
                            : req->getParameter("symbol");
    const auto period = req->getParameter("period");
    const auto from = req->getParameter("from");
    const auto to = req->getParameter("to");
    const auto limit = req->getParameter("limit");
    const auto kind = req->getParameter("kind");
    const auto exchange = req->getParameter("exchange");

    if (!symbol.empty() && !SafeToken(symbol, 64)) {
      return JsonObj(400, Err("bad_symbol", "symbol rejected"));
    }
    if (!period.empty() && !SafeToken(period, 8)) {
      return JsonObj(400, Err("bad_period", "period rejected"));
    }
    if (!from.empty() && !IsoDay(from)) {
      return JsonObj(400, Err("bad_from", "from must be YYYY-MM-DD"));
    }
    if (!to.empty() && !IsoDay(to)) {
      return JsonObj(400, Err("bad_to", "to must be YYYY-MM-DD"));
    }
    if (!limit.empty() && !DigitsOnly(limit)) {
      return JsonObj(400, Err("bad_limit", "limit must be digits"));
    }
    if (!kind.empty() && kind != "auto" && kind != "listed" &&
        kind != "continuous") {
      return JsonObj(400, Err("bad_kind", "kind must be auto|listed|continuous"));
    }
    if (!exchange.empty() && !SafeToken(exchange, 16)) {
      return JsonObj(400, Err("bad_exchange", "exchange rejected"));
    }

    std::string python;
    {
      std::lock_guard<std::mutex> lock(mu_);
      if (python_.empty()) {
        python_ = FindPython();
      }
      python = python_;
    }

    std::vector<std::string> args = {
        "-m",
        "md.history_cli",
        "symbol=" + symbol,
        "period=" + (period.empty() ? "1m" : period),
    };
    if (!from.empty()) {
      args.push_back("from=" + from.substr(0, 10));
    }
    if (!to.empty()) {
      args.push_back("to=" + to.substr(0, 10));
    }
    if (!limit.empty()) {
      args.push_back("limit=" + limit);
    }
    if (!kind.empty()) {
      args.push_back("kind=" + kind);
    }
    if (!exchange.empty()) {
      args.push_back("exchange=" + exchange);
    }

    const auto api_dir = repo_ / "api";
    std::string stdout_text;
    std::string spawn_err;
    const int code = SpawnAndRead(
        python, args, {"PYTHONPATH=" + api_dir.string()}, &stdout_text, &spawn_err);
    if (code < 0) {
      return JsonObj(502, Err("history_spawn_failed",
                              spawn_err.empty() ? "python history failed" : spawn_err));
    }

    std::string line = stdout_text;
    const auto nl = line.find_last_not_of(" \t\r\n");
    if (nl == std::string::npos) {
      return JsonObj(502, Err("history_empty", "history_cli produced no output"));
    }
    line.erase(nl + 1);
    const auto last_break = line.find_last_of('\n');
    if (last_break != std::string::npos) {
      line = line.substr(last_break + 1);
    }

    Json::Value parsed;
    JSONCPP_STRING errs;
    Json::CharReaderBuilder b;
    std::unique_ptr<Json::CharReader> reader(b.newCharReader());
    if (!reader->parse(line.data(), line.data() + line.size(), &parsed, &errs) ||
        !parsed.isObject()) {
      return JsonObj(502, Err("history_bad_json", "history_cli output was not JSON"));
    }
    const int status = parsed.get("ok", true).asBool() ? 200 : 400;
    return JsonObj(status, parsed);
  }

  std::filesystem::path repo_;
  std::mutex mu_;
  std::condition_variable cv_;
  std::deque<Job> queue_;
  bool stopped_ = false;
  std::string python_;
  std::jthread worker_;
};

std::mutex g_mu;
std::shared_ptr<HistoryWorker> g_worker;

}  // namespace

void RegisterMdHistoryRoutes(const std::filesystem::path& repo_root) {
  auto worker = std::make_shared<HistoryWorker>(repo_root);
  {
    std::lock_guard<std::mutex> lock(g_mu);
    g_worker = worker;
  }

  auto handler = [](const drogon::HttpRequestPtr& req,
                    std::function<void(const drogon::HttpResponsePtr&)>&& cb) {
    std::shared_ptr<HistoryWorker> worker;
    {
      std::lock_guard<std::mutex> lock(g_mu);
      worker = g_worker;
    }
    if (!worker) {
      cb(JsonObj(503, Err("history_unavailable", "history route not ready")));
      return;
    }
    worker->Handle(req, std::move(cb));
  };

  drogon::app().registerHandler("/api/md/history", handler, {drogon::Get});
  drogon::app().registerHandler("/md/history", handler, {drogon::Get});
}

void ShutdownMdHistory() {
  std::shared_ptr<HistoryWorker> worker;
  {
    std::lock_guard<std::mutex> lock(g_mu);
    worker = std::move(g_worker);
  }
  if (worker) {
    worker->Shutdown();
  }
}

}  // namespace mystabx::md

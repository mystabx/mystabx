#pragma once

#include "md_bus.hpp"
#include "md_config.hpp"

#include <atomic>
#include <memory>
#include <mutex>
#include <string>
#include <thread>
#include <unordered_set>

namespace mystabx::md {

// Chooses mystabx-md-feed (CTP JSONL pipe) or in-process mock.
// server_api never includes Thost headers — CTP stays in gateway/md-feed.
class MdBridge {
 public:
  explicit MdBridge(TickBus& bus);
  ~MdBridge();

  MdBridge(const MdBridge&) = delete;
  MdBridge& operator=(const MdBridge&) = delete;

  void start();
  void stop();
  void ensure_instruments(const std::unordered_set<std::string>& instruments);

  const Settings& settings() const { return settings_; }
  std::string mode() const;  // mock | ctp
  std::string note() const;
  // Badge env: mock ⇒ sim; ctp ⇒ settings.env_mode (sim|live). Never ctp⇒live.
  std::string trading_env() const;
  Json::Value status_json() const;

 private:
  void start_mock_locked(const std::unordered_set<std::string>& instruments);
  void start_ctp_locked(const std::unordered_set<std::string>& instruments);
  void mock_loop();
  void ctp_reader_loop();

  TickBus& bus_;
  Settings settings_;
  mutable std::mutex mu_;
  std::string mode_ = "mock";
  std::string note_;
  bool started_ = false;

  std::atomic<bool> stop_{false};
  std::thread worker_;
  // pipe ends for md-feed child (posix).
  int child_stdout_fd_ = -1;
  pid_t child_pid_ = -1;
  std::unordered_set<std::string> instruments_;
};

}  // namespace mystabx::md

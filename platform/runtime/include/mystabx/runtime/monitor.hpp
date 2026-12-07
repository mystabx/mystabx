#pragma once

#include <string>

namespace mystabx::runtime {

struct MonitorConfig {
  std::string bind{"127.0.0.1:8787"};
};

/// HTTP/WS Monitor surface lives in C++ Runtime (architecture §11).
/// Skeleton exposes health text only; real sockets come later.
class MonitorApi {
 public:
  explicit MonitorApi(MonitorConfig config);

  std::string health_json() const;
  const MonitorConfig& config() const noexcept { return config_; }

 private:
  MonitorConfig config_;
};

}  // namespace mystabx::runtime

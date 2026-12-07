#pragma once

#include "mystabx/runtime/guardian.hpp"
#include "mystabx/runtime/monitor.hpp"

#include <string>

namespace mystabx::runtime {

struct RuntimeConfig {
  bool allow_live{false};
  std::string mode{"sim"};
  RiskLimits risk{};
  MonitorConfig monitor{};
};

class Runtime {
 public:
  explicit Runtime(RuntimeConfig config);

  bool start();
  Guardian& guardian() noexcept { return guardian_; }
  MonitorApi& monitor() noexcept { return monitor_; }

 private:
  RuntimeConfig config_;
  Guardian guardian_;
  MonitorApi monitor_;
};

}  // namespace mystabx::runtime

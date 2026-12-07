#include "mystabx/runtime/monitor.hpp"

namespace mystabx::runtime {

MonitorApi::MonitorApi(MonitorConfig config) : config_(std::move(config)) {}

std::string MonitorApi::health_json() const {
  return R"({"status":"ok","service":"mystabx-runtime-monitor"})";
}

}  // namespace mystabx::runtime

#include "mystabx/runtime/runtime.hpp"

namespace mystabx::runtime {

Runtime::Runtime(RuntimeConfig config)
    : config_(std::move(config)),
      guardian_(config_.risk),
      monitor_(config_.monitor) {}

bool Runtime::start() {
  // A5: refuse live without explicit allow_live.
  if (config_.mode == "live" && !config_.allow_live) {
    return false;
  }
  return true;
}

}  // namespace mystabx::runtime

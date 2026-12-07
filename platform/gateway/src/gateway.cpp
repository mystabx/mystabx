#include "mystabx/gateway/gateway.hpp"

namespace mystabx::gateway {

Gateway::Gateway(GatewayConfig config) : config_(std::move(config)) {}

bool Gateway::start() {
  // Mock path: enqueue a synthetic heartbeat without touching CTP.
  queue_.enqueue(CallbackEvent{"heartbeat", R"({"source":"mock"})"});
  return true;
}

}  // namespace mystabx::gateway

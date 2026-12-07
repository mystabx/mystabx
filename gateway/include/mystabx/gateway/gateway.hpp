#pragma once

#include "mystabx/gateway/callback_queue.hpp"

#include <string>

namespace mystabx::gateway {

struct GatewayConfig {
  std::string mode{"mock"};  // mock | sim (CTP later)
  std::string md_shm{"/mystabx/md"};
  std::string control_uds{"/tmp/mystabx-control.sock"};
};

/// Sole module allowed to link CTP SDK. Default skeleton is mock-only.
class Gateway {
 public:
  explicit Gateway(GatewayConfig config);

  bool start();
  CallbackQueue& queue() noexcept { return queue_; }
  const GatewayConfig& config() const noexcept { return config_; }

 private:
  GatewayConfig config_;
  CallbackQueue queue_;
};

}  // namespace mystabx::gateway

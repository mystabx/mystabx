#include "mystabx/gateway/gateway.hpp"

#include <cstdlib>
#include <iostream>

int main() {
  mystabx::gateway::GatewayConfig config;
  config.mode = "mock";

  mystabx::gateway::Gateway gateway(config);
  if (!gateway.start()) {
    std::cerr << "mystabx-gateway: failed to start\n";
    return EXIT_FAILURE;
  }

  const auto event = gateway.queue().try_dequeue();
  std::cout << "mystabx-gateway skeleton started (mode=mock)\n";
  if (event) {
    std::cout << "queued event: " << event->kind << '\n';
  }
  return EXIT_SUCCESS;
}

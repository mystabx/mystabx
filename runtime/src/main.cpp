#include "mystabx/runtime/runtime.hpp"

#include <cstdlib>
#include <iostream>

int main() {
  mystabx::runtime::RuntimeConfig config;
  config.mode = "sim";
  config.allow_live = false;

  mystabx::runtime::Runtime runtime(config);
  if (!runtime.start()) {
    std::cerr << "mystabx-runtime: refused to start (live gate)\n";
    return EXIT_FAILURE;
  }

  std::cout << runtime.monitor().health_json() << '\n';
  std::cout << "mystabx-runtime skeleton started (mode=sim)\n";
  return EXIT_SUCCESS;
}

#include "mystabx_abi.hpp"

#include "mystabx/catalog/catalog.hpp"

#include <cstdlib>
#include <cstring>
#include <string>

extern "C" const char* mystabx_core_version(void) {
  return "0.4.2";
}

extern "C" char* mystabx_catalog_smoke(const char* root_path) {
  const char* root = (root_path != nullptr && root_path[0] != '\0') ? root_path : ".";
  mystabx::catalog::Catalog catalog(root);
  const auto history = catalog.list_history("rb");
  std::string out = "catalog.root=";
  out += catalog.root();
  out += "; history.count=";
  out += std::to_string(history.size());
  out += "; core=";
  out += mystabx_core_version();
  char* copy = static_cast<char*>(std::malloc(out.size() + 1));
  if (copy == nullptr) {
    return nullptr;
  }
  std::memcpy(copy, out.c_str(), out.size() + 1);
  return copy;
}

extern "C" void mystabx_string_free(char* s) {
  std::free(s);
}

#pragma once

#ifdef __cplusplus
extern "C" {
#endif

/// Minimal C ABI for the macOS ObjC++/Swift bridge.
/// Backed by existing C++ modules (currently catalog smoke + version stub).
const char* mystabx_core_version(void);

/// Returns a heap-allocated UTF-8 string (caller frees with mystabx_string_free)
/// describing a Catalog smoke call against the given root path.
char* mystabx_catalog_smoke(const char* root_path);

void mystabx_string_free(char* s);

#ifdef __cplusplus
}
#endif

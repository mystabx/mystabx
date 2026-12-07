add_library(mystabx_catalog
  src/catalog.cpp
)
add_library(mystabx::catalog ALIAS mystabx_catalog)

target_include_directories(mystabx_catalog
  PUBLIC
    ${CMAKE_CURRENT_SOURCE_DIR}/include
)

target_compile_features(mystabx_catalog PUBLIC cxx_std_20)

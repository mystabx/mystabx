add_library(mystabx_engine
  src/engine.cpp
)
add_library(mystabx::engine ALIAS mystabx_engine)

target_include_directories(mystabx_engine
  PUBLIC
    ${CMAKE_CURRENT_SOURCE_DIR}/include
)

target_link_libraries(mystabx_engine
  PUBLIC
    mystabx::catalog
)

target_compile_features(mystabx_engine PUBLIC cxx_std_20)

# A8: engine must build without ctp-gateway / CTP.

add_library(mystabx_ipc
  src/frame.cpp
)
add_library(mystabx::ipc ALIAS mystabx_ipc)

target_include_directories(mystabx_ipc
  PUBLIC
    ${CMAKE_CURRENT_SOURCE_DIR}/include
)

target_compile_features(mystabx_ipc PUBLIC cxx_std_20)

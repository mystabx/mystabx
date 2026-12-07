add_library(mystabx_runtime_lib
  src/guardian.cpp
  src/monitor.cpp
  src/runtime.cpp
)
add_library(mystabx::runtime ALIAS mystabx_runtime_lib)

target_include_directories(mystabx_runtime_lib
  PUBLIC
    ${CMAKE_CURRENT_SOURCE_DIR}/include
)

target_link_libraries(mystabx_runtime_lib
  PUBLIC
    mystabx::ipc
    mystabx::engine
)

target_compile_features(mystabx_runtime_lib PUBLIC cxx_std_20)

if(MYSTABX_BUILD_RUNTIME)
  add_executable(mystabx-runtime src/main.cpp)
  target_link_libraries(mystabx-runtime PRIVATE mystabx::runtime)
endif()

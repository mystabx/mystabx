add_library(mystabx_gateway_lib
  src/callback_queue.cpp
  src/gateway.cpp
)
add_library(mystabx::gateway ALIAS mystabx_gateway_lib)

target_include_directories(mystabx_gateway_lib
  PUBLIC
    ${CMAKE_CURRENT_SOURCE_DIR}/include
)

target_link_libraries(mystabx_gateway_lib
  PUBLIC
    mystabx::ipc
)

target_compile_features(mystabx_gateway_lib PUBLIC cxx_std_20)

# CTP is optional and must not leak into engine (A8 / R11).
if(MYSTABX_WITH_CTP)
  target_compile_definitions(mystabx_gateway_lib PUBLIC MYSTABX_WITH_CTP=1)
  message(STATUS "mystabx-gateway: MYSTABX_WITH_CTP enabled (local SDK expected)")
else()
  message(STATUS "mystabx-gateway: building mock-only (no CTP SDK)")
endif()

add_executable(mystabx-gateway src/main.cpp)
target_link_libraries(mystabx-gateway PRIVATE mystabx::gateway)

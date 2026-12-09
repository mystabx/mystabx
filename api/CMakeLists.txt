# server_api — thin Drogon REST + WebSocket process (no CTP / Thost headers).
cmake_minimum_required(VERSION 3.20)

option(MYSTABX_BUILD_SERVER_API "Build C++ server_api (requires Drogon)" ON)

if(NOT MYSTABX_BUILD_SERVER_API)
  message(STATUS "api: MYSTABX_BUILD_SERVER_API=OFF — skip server_api")
  return()
endif()

# Homebrew / system Drogon (optional: build continues without it when OFF below).
list(APPEND CMAKE_PREFIX_PATH "/opt/homebrew" "/usr/local" "/opt/homebrew/opt/drogon")

find_package(Drogon QUIET)
if(NOT Drogon_FOUND)
  message(WARNING
    "api: Drogon not found — skip server_api.\n"
    "  macOS: brew install drogon\n"
    "  Then reconfigure: cmake -S . -B build")
  return()
endif()

add_executable(server_api
  src/main.cpp
  src/docs_api.cpp
  src/md_bus.cpp
  src/md_config.cpp
  src/md_bridge.cpp
  src/md_history.cpp
  src/md_ws.cpp
  src/settings_api.cpp
)

target_compile_features(server_api PRIVATE cxx_std_20)
target_include_directories(server_api PRIVATE
  "${CMAKE_CURRENT_SOURCE_DIR}/include"
)
target_link_libraries(server_api PRIVATE Drogon::Drogon)

# Do NOT link CTP / Thost into server_api. Md ticks arrive via process pipe
# from mystabx-md-feed (gateway) or as in-process mock ticks.

set_target_properties(server_api PROPERTIES
  RUNTIME_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/api"
  OUTPUT_NAME "server_api"
)

message(STATUS "api: server_api (Drogon) enabled → ${CMAKE_BINARY_DIR}/api/server_api")

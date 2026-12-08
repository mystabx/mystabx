cmake_minimum_required(VERSION 3.20)
project(mystabx LANGUAGES CXX)

set(CMAKE_EXPORT_COMPILE_COMMANDS ON)
set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)

if(NOT CMAKE_BUILD_TYPE AND NOT CMAKE_CONFIGURATION_TYPES)
  set(CMAKE_BUILD_TYPE RelWithDebInfo CACHE STRING "Build type" FORCE)
endif()

option(MYSTABX_BUILD_GATEWAY "Build mystabx-gateway (CTP optional)" ON)
option(MYSTABX_WITH_CTP "Link real CTP SDK under third_party/ctp" OFF)

# SDK root (architecture: repo-root third_party/)
set(MYSTABX_CTP_ROOT "${CMAKE_SOURCE_DIR}/third_party/ctp" CACHE PATH "CTP SDK root")

enable_testing()

# C++ HTTP/WS binary: server_api (was historically mystabx-server).
# Requires Drogon (brew install drogon). start.sh prefers build/api/server_api.
add_subdirectory(api)

if(MYSTABX_BUILD_GATEWAY)
  add_subdirectory(gateway)
endif()

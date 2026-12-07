cmake_minimum_required(VERSION 3.20)
project(mystabx_platform LANGUAGES CXX)

# Compile commands for clangd / IDE
set(CMAKE_EXPORT_COMPILE_COMMANDS ON)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)

if(NOT CMAKE_BUILD_TYPE AND NOT CMAKE_CONFIGURATION_TYPES)
  set(CMAKE_BUILD_TYPE RelWithDebInfo CACHE STRING "Build type" FORCE)
endif()

option(MYSTABX_BUILD_GATEWAY "Build mystabx-ctp-gateway (CTP optional)" ON)
option(MYSTABX_BUILD_RUNTIME "Build mystabx-runtime" ON)
option(MYSTABX_BUILD_BINDINGS "Build nanobind research._engine (requires Python)" OFF)
option(MYSTABX_WITH_CTP "Link real CTP SDK under ctp-gateway/third_party/ctp" OFF)

enable_testing()

add_subdirectory(ipc)
add_subdirectory(catalog)
add_subdirectory(engine)
add_subdirectory(backtest)
add_subdirectory(runtime)

if(MYSTABX_BUILD_GATEWAY)
  add_subdirectory(ctp-gateway)
endif()

if(MYSTABX_BUILD_BINDINGS)
  add_subdirectory(bindings)
endif()

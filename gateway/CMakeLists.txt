# mystabx-gateway — scaffold placeholder (no sources yet)
cmake_minimum_required(VERSION 3.20)
project(mystabx-gateway LANGUAGES CXX)

# Target name preserved: mystabx-gateway (no ctp- prefix)
add_library(mystabx-gateway INTERFACE)
target_include_directories(mystabx-gateway INTERFACE
  "${CMAKE_CURRENT_SOURCE_DIR}/include"
)

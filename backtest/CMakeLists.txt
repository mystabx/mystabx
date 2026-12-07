add_library(mystabx_backtest
  src/backtest.cpp
)
add_library(mystabx::backtest ALIAS mystabx_backtest)

target_include_directories(mystabx_backtest
  PUBLIC
    ${CMAKE_CURRENT_SOURCE_DIR}/include
)

target_link_libraries(mystabx_backtest
  PUBLIC
    mystabx::engine
    mystabx::catalog
)

target_compile_features(mystabx_backtest PUBLIC cxx_std_20)

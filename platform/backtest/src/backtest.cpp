#include "mystabx/backtest/backtest.hpp"

namespace mystabx::backtest {

BacktestReport BacktestRuntime::run(const BacktestRequest& request) const {
  BacktestReport report;
  report.strategy_id = request.strategy_id;
  if (request.data_snapshot_id.empty()) {
    report.accepted = false;
    report.message = "data_snapshot_id required";
    return report;
  }
  report.accepted = true;
  report.message = "skeleton accepted (no replay yet)";
  return report;
}

}  // namespace mystabx::backtest

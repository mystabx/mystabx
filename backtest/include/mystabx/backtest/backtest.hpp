#pragma once

#include <string>

namespace mystabx::backtest {

struct BacktestRequest {
  std::string strategy_id;
  std::string data_snapshot_id;
};

struct BacktestReport {
  std::string strategy_id;
  bool accepted{false};
  std::string message;
};

/// Replay / cost-model stub. Rejects requests missing snapshot id (A9 spirit).
class BacktestRuntime {
 public:
  BacktestReport run(const BacktestRequest& request) const;
};

}  // namespace mystabx::backtest

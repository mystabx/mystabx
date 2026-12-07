#include "mystabx/runtime/guardian.hpp"

namespace mystabx::runtime {

Guardian::Guardian(RiskLimits limits) : limits_(limits) {}

RiskDecision Guardian::check(const OrderIntent& intent) const {
  if (intent.volume <= 0) {
    return {false, "volume must be positive"};
  }
  if (intent.volume > limits_.max_order_volume) {
    return {false, "max_order_volume exceeded"};
  }
  return {true, "ok"};
}

}  // namespace mystabx::runtime

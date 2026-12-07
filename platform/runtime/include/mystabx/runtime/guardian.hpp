#pragma once

#include <cstdint>
#include <string>

namespace mystabx::runtime {

struct RiskLimits {
  std::int64_t max_order_volume{5};
  double max_daily_loss{50000.0};
};

struct OrderIntent {
  std::string instrument;
  std::int64_t volume{0};
  double price{0.0};
};

struct RiskDecision {
  bool allowed{false};
  std::string reason;
};

/// Local-authority risk gate (R5). Parameters are not writable from untrusted clients.
class Guardian {
 public:
  explicit Guardian(RiskLimits limits);

  RiskDecision check(const OrderIntent& intent) const;
  const RiskLimits& limits() const noexcept { return limits_; }

 private:
  RiskLimits limits_;
};

}  // namespace mystabx::runtime

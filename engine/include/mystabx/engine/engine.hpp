#pragma once

#include <cstdint>
#include <string>
#include <vector>

namespace mystabx::engine {

struct FactorPlan {
  std::string name;
  std::vector<std::string> inputs;
  std::int64_t asof_ts{0};
};

struct FactorMatrix {
  std::string name;
  std::size_t rows{0};
  std::size_t cols{0};
};

/// Factor engine stub — no CTP dependency (architecture §3.2).
class Engine {
 public:
  FactorMatrix run(const FactorPlan& plan) const;
};

}  // namespace mystabx::engine

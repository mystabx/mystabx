#include "mystabx/engine/engine.hpp"

namespace mystabx::engine {

FactorMatrix Engine::run(const FactorPlan& plan) const {
  FactorMatrix out;
  out.name = plan.name;
  out.rows = 0;
  out.cols = plan.inputs.size();
  return out;
}

}  // namespace mystabx::engine

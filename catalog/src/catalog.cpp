#include "mystabx/catalog/catalog.hpp"

namespace mystabx::catalog {

Catalog::Catalog(std::string root) : root_(std::move(root)) {}

std::vector<DatasetRef> Catalog::list_history(const std::string& /*symbol*/) const {
  // Skeleton: no inventing continuous series when files are missing (R8).
  return {};
}

std::optional<DatasetRef> Catalog::resolve_snapshot(const std::string& /*snapshot_id*/) const {
  return std::nullopt;
}

}  // namespace mystabx::catalog

#pragma once

#include <optional>
#include <string>
#include <vector>

namespace mystabx::catalog {

struct DatasetRef {
  std::string snapshot_id;
  std::string relative_path;
};

/// Data directory / gap awareness skeleton (Parquet wiring comes later).
class Catalog {
 public:
  explicit Catalog(std::string root);

  const std::string& root() const noexcept { return root_; }

  std::vector<DatasetRef> list_history(const std::string& symbol) const;
  std::optional<DatasetRef> resolve_snapshot(const std::string& snapshot_id) const;

 private:
  std::string root_;
};

}  // namespace mystabx::catalog

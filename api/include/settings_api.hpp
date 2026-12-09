#pragma once

#include <filesystem>

namespace mystabx {

// GET /api/settings/catalog|environments|data-sources
// Cold path: runs api/settings_catalog.py and returns its JSON. No secrets are
// added in C++; the script is the only catalog implementation.
void RegisterSettingsRoutes(const std::filesystem::path& repo_root);

}  // namespace mystabx

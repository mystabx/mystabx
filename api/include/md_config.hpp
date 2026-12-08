#pragma once

#include <filesystem>
#include <optional>
#include <string>

namespace mystabx::md {

struct Settings {
  std::string corn_main = "c2705";
  std::string default_inst = "c2705";
  bool ctp_frameworks_present = false;
  bool hongyuan_local_present = false;
  std::optional<std::filesystem::path> md_feed_bin;
  std::string md_front = "tcp://101.230.79.235:32213";
  std::string broker_id = "3070";
  std::string user_id;
  std::string password;
  std::filesystem::path flow_dir;
  std::filesystem::path repo_root;

  bool ctp_assets_ready() const {
    return ctp_frameworks_present && hongyuan_local_present;
  }
};

// Load deploy/config/*.toml + env. Never logs secrets.
Settings LoadSettings(const std::filesystem::path& repo_root);

}  // namespace mystabx::md

#include "md_config.hpp"

#include <cstdlib>
#include <fstream>
#include <sstream>
#include <unordered_map>

namespace mystabx::md {
namespace {

std::string Trim(std::string s) {
  while (!s.empty() && (s.back() == ' ' || s.back() == '\t' || s.back() == '\r')) {
    s.pop_back();
  }
  size_t i = 0;
  while (i < s.size() && (s[i] == ' ' || s[i] == '\t')) {
    ++i;
  }
  return s.substr(i);
}

std::string StripInlineComment(const std::string& val) {
  bool in_q = false;
  std::string out;
  out.reserve(val.size());
  for (char ch : val) {
    if (ch == '"') {
      in_q = !in_q;
    }
    if (ch == '#' && !in_q) {
      break;
    }
    out.push_back(ch);
  }
  return Trim(out);
}

void LoadTomlFlat(const std::filesystem::path& path,
                  std::unordered_map<std::string, std::string>& out) {
  std::ifstream in(path);
  if (!in) {
    return;
  }
  std::string line;
  while (std::getline(in, line)) {
    auto t = Trim(line);
    if (t.empty() || t[0] == '#' || t[0] == '[') {
      continue;
    }
    auto eq = t.find('=');
    if (eq == std::string::npos) {
      continue;
    }
    auto key = Trim(t.substr(0, eq));
    auto val = StripInlineComment(t.substr(eq + 1));
    if (val.size() >= 2 && val.front() == '"' && val.back() == '"') {
      val = val.substr(1, val.size() - 2);
    }
    out[key] = val;
  }
}

std::string ExpandEnv(const std::string& value) {
  if (value.size() >= 3 && value.front() == '$' && value[1] == '{' &&
      value.back() == '}') {
    const auto name = value.substr(2, value.size() - 3);
    if (const char* v = std::getenv(name.c_str())) {
      return v;
    }
    return {};
  }
  return value;
}

bool FrameworksPresent(const std::filesystem::path& root) {
  const auto mac =
      root / "third_party/ctp/macos-universal/lib/thostmduserapi_se.framework";
  const auto lin =
      root / "third_party/ctp/linux-x86_64/lib/libthostmduserapi_se.so";
  return std::filesystem::is_directory(mac) || std::filesystem::is_regular_file(lin);
}

std::optional<std::filesystem::path> FindMdFeedBin(
    const std::filesystem::path& root) {
  const std::filesystem::path candidates[] = {
      root / "build/gateway/mystabx-md-feed",
      root / "build/mystabx-md-feed",
      root / "build/bin/mystabx-md-feed",
  };
  for (const auto& p : candidates) {
    std::error_code ec;
    if (std::filesystem::is_regular_file(p, ec)) {
      auto perms = std::filesystem::status(p, ec).permissions();
      if (!ec &&
          (perms & std::filesystem::perms::owner_exec) !=
              std::filesystem::perms::none) {
        return p;
      }
    }
  }
  return std::nullopt;
}

}  // namespace

Settings LoadSettings(const std::filesystem::path& repo_root) {
  Settings s;
  s.repo_root = repo_root;

  std::unordered_map<std::string, std::string> merged;
  const std::filesystem::path files[] = {
      repo_root / "deploy/config/md.toml.example",
      repo_root / "deploy/config/md.local.toml",
      repo_root / "deploy/config/hongyuan.toml.example",
      repo_root / "deploy/config/hongyuan.local.toml",
  };
  for (const auto& f : files) {
    LoadTomlFlat(f, merged);
  }

  auto env_or = [](const char* key) -> std::string {
    if (const char* v = std::getenv(key)) {
      return v;
    }
    return {};
  };

  auto pick = [&](const char* env_key, const char* toml_key,
                  const std::string& fallback) {
    auto e = env_or(env_key);
    if (!e.empty()) {
      return e;
    }
    auto it = merged.find(toml_key);
    if (it != merged.end() && !it->second.empty()) {
      return it->second;
    }
    return fallback;
  };

  s.corn_main = pick("MYSTABX_CORN_MAIN", "corn_main", "c2705");
  s.default_inst = pick("MYSTABX_MD_DEFAULT_INST", "default_inst", s.corn_main);
  {
    auto it = merged.find("broker_id");
    s.broker_id = (it != merged.end() && !it->second.empty()) ? it->second : "3070";
  }
  {
    auto it = merged.find("md_front");
    s.md_front = (it != merged.end() && !it->second.empty())
                     ? it->second
                     : "tcp://101.230.79.235:32213";
  }
  s.user_id = ExpandEnv(pick("MYSTABX_CTP_USER", "user_id", ""));
  s.password = ExpandEnv(pick("MYSTABX_CTP_PASSWORD", "password", ""));

  // Prefer explicit trading_env / env_mode; MYSTABX_TRADING_ENV overrides toml.
  {
    auto e = env_or("MYSTABX_TRADING_ENV");
    if (e.empty()) {
      e = env_or("MYSTABX_ENV_MODE");
    }
    if (e.empty()) {
      if (auto it = merged.find("trading_env"); it != merged.end()) {
        e = it->second;
      }
    }
    if (e.empty()) {
      if (auto it = merged.find("env_mode"); it != merged.end()) {
        e = it->second;
      }
    }
    s.env_mode = NormalizeTradingEnv(e);
  }

  std::string flow = "./data/ctp/hongyuan";
  if (auto it = merged.find("ctp_flow"); it != merged.end() && !it->second.empty()) {
    flow = it->second;
  }
  std::filesystem::path flow_path(flow);
  s.flow_dir = flow_path.is_absolute() ? flow_path : (repo_root / flow_path);

  const auto hy_local = repo_root / "deploy/config/hongyuan.local.toml";
  s.hongyuan_local_present = std::filesystem::is_regular_file(hy_local);
  s.ctp_frameworks_present = FrameworksPresent(repo_root);
  s.md_feed_bin = FindMdFeedBin(repo_root);
  return s;
}

std::string NormalizeTradingEnv(const std::string& raw) {
  std::string v;
  v.reserve(raw.size());
  for (char ch : raw) {
    if (ch >= 'A' && ch <= 'Z') {
      v.push_back(static_cast<char>(ch - 'A' + 'a'));
    } else if (ch != ' ' && ch != '\t') {
      v.push_back(ch);
    }
  }
  if (v == "live" || v == "prod" || v == "production" || v == "real") {
    return "live";
  }
  // sim / simulation / paper / empty / unknown → sim (Hongyuan default).
  return "sim";
}

std::string Settings::trading_env() const { return NormalizeTradingEnv(env_mode); }

}  // namespace mystabx::md

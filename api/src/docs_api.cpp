#include "docs_api.hpp"

#include <algorithm>
#include <cctype>
#include <cstdlib>
#include <filesystem>
#include <fstream>
#include <sstream>
#include <string_view>
#include <unordered_set>
#include <vector>

namespace fs = std::filesystem;

namespace mystabx::docs {
namespace {

const std::unordered_set<std::string> kSlugs = {
    "brokers",  "marketdata", "trading", "risk",     "backtest",
    "guides",   "examples",   "commands", "config",  "api",
    "topics",   "learn",      "playbook",
};

const std::vector<std::string> kSlugOrder = {
    "brokers",  "marketdata", "trading", "risk",     "backtest",
    "guides",   "examples",   "commands", "config",  "api",
    "topics",   "learn",      "playbook",
};

/** Portal aliases for root docs/*.md → (slug, stem) → filename. */
struct RootAlias {
  const char* slug;
  const char* stem;
  const char* file;
};

const RootAlias kRootAliases[] = {
    {"topics", "product-design", "product-design.md"},
    {"topics", "changelog", "changelog.md"},
    {"topics", "versioning", "versioning.md"},
};

const char* RootAliasFile(const std::string& slug, const std::string& stem) {
  for (const auto& a : kRootAliases) {
    if (slug == a.slug && stem == a.stem) return a.file;
  }
  return nullptr;
}

bool SafeSlugShape(std::string_view s) {
  if (s.empty() || s.size() > 64) return false;
  if (!std::islower(static_cast<unsigned char>(s[0]))) return false;
  for (char c : s) {
    const auto u = static_cast<unsigned char>(c);
    if (!(std::islower(u) || std::isdigit(u) || c == '-')) return false;
  }
  return true;
}

bool SafeStem(std::string_view s) {
  if (s.empty() || s.size() > 128) return false;
  if (!(std::isalnum(static_cast<unsigned char>(s[0])))) return false;
  for (char c : s) {
    const auto u = static_cast<unsigned char>(c);
    if (!(std::isalnum(u) || c == '.' || c == '_' || c == '-')) return false;
  }
  if (s.find("..") != std::string_view::npos) return false;
  return true;
}

std::string StemFromParam(std::string name) {
  if (name.size() > 3 && name.ends_with(".md")) {
    name.resize(name.size() - 3);
  }
  return name;
}

/** Strip optional YAML frontmatter; fill access out-param when present. */
std::string BodyAfterFrontmatter(const std::string& text, std::string* access_out) {
  if (access_out) *access_out = "all";
  std::string_view src = text;
  if (!src.empty() && static_cast<unsigned char>(src[0]) == 0xEF) {
    // UTF-8 BOM
    if (src.size() >= 3) src.remove_prefix(3);
  }
  if (!src.starts_with("---")) return text;
  std::istringstream in{std::string(src)};
  std::string line;
  if (!std::getline(in, line)) return text;
  auto trim = [](std::string s) {
    auto a = s.find_first_not_of(" \t\r");
    if (a == std::string::npos) return std::string{};
    auto b = s.find_last_not_of(" \t\r");
    return s.substr(a, b - a + 1);
  };
  if (trim(line) != "---") return text;
  std::string access = "all";
  while (std::getline(in, line)) {
    auto t = trim(line);
    if (t == "---") {
      std::string body;
      std::string rest;
      while (std::getline(in, rest)) {
        body.append(rest);
        body.push_back('\n');
      }
      if (access_out) *access_out = access;
      return body;
    }
    if (t.empty() || t[0] == '#') continue;
    auto colon = t.find(':');
    if (colon == std::string::npos) continue;
    auto key = trim(t.substr(0, colon));
    auto val = trim(t.substr(colon + 1));
    if (!val.empty() && (val.front() == '"' || val.front() == '\'')) {
      val = val.substr(1);
      if (!val.empty() && (val.back() == '"' || val.back() == '\'')) val.pop_back();
    }
    if (key == "access") {
      if (val == "all" || val == "lite" || val == "pro" || val == "ultra") {
        access = val;
      }
    }
  }
  return text;
}

std::string TitleFromMd(const std::string& text, const std::string& fallback) {
  std::string access;
  const auto body = BodyAfterFrontmatter(text, &access);
  std::istringstream in(body);
  std::string line;
  while (std::getline(in, line)) {
    auto start = line.find_first_not_of(" \t");
    if (start == std::string::npos) continue;
    if (line.compare(start, 2, "# ") == 0) {
      auto t = line.substr(start + 2);
      auto end = t.find_last_not_of(" \t\r");
      if (end == std::string::npos) return fallback;
      return t.substr(0, end + 1);
    }
  }
  return fallback;
}

std::string AccessFromMd(const std::string& text) {
  std::string access = "all";
  BodyAfterFrontmatter(text, &access);
  return access;
}

std::string ReadAll(const fs::path& p) {
  std::ifstream in(p, std::ios::binary);
  if (!in) return {};
  std::ostringstream ss;
  ss << in.rdbuf();
  return ss.str();
}

}  // namespace

std::string DocsRoot() {
  if (const char* env = std::getenv("MYSTABX_ROOT"); env && env[0]) {
    return (fs::path(env) / "docs").string();
  }
  return (fs::current_path() / "docs").string();
}

bool IsAllowedSlug(const std::string& slug) {
  return SafeSlugShape(slug) && kSlugs.count(slug) > 0;
}

Json::Value ListCountsJson() {
  Json::Value root(Json::objectValue);
  root["ok"] = true;
  Json::Value dirs(Json::arrayValue);
  const fs::path base(DocsRoot());
  for (const auto& slug : kSlugOrder) {
    Json::Value row(Json::objectValue);
    row["slug"] = slug;
    std::unordered_set<std::string> names;
    const fs::path dir = base / slug;
    std::error_code ec;
    if (fs::is_directory(dir, ec)) {
      for (const auto& ent : fs::directory_iterator(dir, ec)) {
        if (ec) break;
        if (!ent.is_regular_file()) continue;
        if (ent.path().extension() == ".md") {
          names.insert(ent.path().stem().string());
        }
      }
    }
    for (const auto& a : kRootAliases) {
      if (slug != a.slug) continue;
      std::error_code fec;
      if (fs::is_regular_file(base / a.file, fec)) names.insert(a.stem);
    }
    row["count"] = static_cast<int>(names.size());
    dirs.append(row);
  }
  root["dirs"] = dirs;
  return root;
}

std::optional<Json::Value> ListFilesJson(const std::string& slug) {
  if (!IsAllowedSlug(slug)) return std::nullopt;
  Json::Value root(Json::objectValue);
  root["ok"] = true;
  root["slug"] = slug;
  Json::Value files(Json::arrayValue);
  const fs::path dir = fs::path(DocsRoot()) / slug;
  std::error_code ec;
  std::vector<fs::path> paths;
  if (fs::is_directory(dir, ec)) {
    for (const auto& ent : fs::directory_iterator(dir, ec)) {
      if (ec) break;
      if (!ent.is_regular_file()) continue;
      if (ent.path().extension() != ".md") continue;
      paths.push_back(ent.path());
    }
  }
  std::sort(paths.begin(), paths.end(), [](const fs::path& a, const fs::path& b) {
    auto la = a.filename().string();
    auto lb = b.filename().string();
    std::transform(la.begin(), la.end(), la.begin(),
                   [](unsigned char c) { return static_cast<char>(std::tolower(c)); });
    std::transform(lb.begin(), lb.end(), lb.begin(),
                   [](unsigned char c) { return static_cast<char>(std::tolower(c)); });
    return la < lb;
  });
  std::unordered_set<std::string> seen;
  for (const auto& p : paths) {
    const auto stem = p.stem().string();
    seen.insert(stem);
    const auto text = ReadAll(p);
    Json::Value row(Json::objectValue);
    row["name"] = stem;
    row["file"] = p.filename().string();
    row["title"] = TitleFromMd(text, stem);
    row["access"] = AccessFromMd(text);
    files.append(row);
  }
  const fs::path docs_base(DocsRoot());
  for (const auto& a : kRootAliases) {
    if (slug != a.slug || seen.count(a.stem)) continue;
    std::error_code fec;
    const fs::path ap = docs_base / a.file;
    if (!fs::is_regular_file(ap, fec)) continue;
    const auto text = ReadAll(ap);
    Json::Value row(Json::objectValue);
    row["name"] = a.stem;
    row["file"] = a.file;
    row["title"] = TitleFromMd(text, a.stem);
    row["access"] = AccessFromMd(text);
    files.append(row);
  }
  root["files"] = files;
  root["count"] = static_cast<int>(files.size());
  return root;
}

std::optional<Json::Value> ReadFileJson(const std::string& slug,
                                        const std::string& name) {
  if (!IsAllowedSlug(slug)) return std::nullopt;
  const auto stem = StemFromParam(name);
  if (!SafeStem(stem)) return std::nullopt;

  std::error_code ec;
  const fs::path docs_root = fs::weakly_canonical(fs::path(DocsRoot()), ec);
  if (ec || !fs::is_directory(docs_root, ec)) return std::nullopt;

  fs::path file;
  if (const char* alias = RootAliasFile(slug, stem)) {
    file = fs::weakly_canonical(docs_root / alias, ec);
    if (ec || !fs::is_regular_file(file, ec)) return std::nullopt;
    const auto root_s = docs_root.string();
    const auto file_s = file.string();
    if (file_s.compare(0, root_s.size(), root_s) != 0) return std::nullopt;
    if (file_s.size() > root_s.size() &&
        file_s[root_s.size()] != fs::path::preferred_separator) {
      return std::nullopt;
    }
  } else {
    const fs::path base = fs::weakly_canonical(docs_root / slug, ec);
    if (ec || !fs::is_directory(base, ec)) return std::nullopt;
    file = fs::weakly_canonical(base / (stem + ".md"), ec);
    if (ec || !fs::is_regular_file(file, ec)) return std::nullopt;
    const auto base_s = base.string();
    const auto file_s = file.string();
    if (file_s.compare(0, base_s.size(), base_s) != 0) return std::nullopt;
    if (file_s.size() > base_s.size() &&
        file_s[base_s.size()] != fs::path::preferred_separator) {
      return std::nullopt;
    }
  }

  const auto content = ReadAll(file);
  Json::Value root(Json::objectValue);
  root["ok"] = true;
  root["slug"] = slug;
  root["name"] = stem;
  root["file"] = file.filename().string();
  root["title"] = TitleFromMd(content, stem);
  root["access"] = AccessFromMd(content);
  root["content"] = content;
  return root;
}

}  // namespace mystabx::docs

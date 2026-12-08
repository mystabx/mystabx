#pragma once

#include <json/json.h>

#include <optional>
#include <string>

namespace mystabx::docs {

/** Resolve repo docs/ (MYSTABX_ROOT or cwd-relative). */
std::string DocsRoot();

bool IsAllowedSlug(const std::string& slug);

/** GET /api/docs → { ok, dirs:[{slug,count}] } */
Json::Value ListCountsJson();

/** GET /api/docs/:slug → { ok, slug, files, count } or nullopt if bad slug */
std::optional<Json::Value> ListFilesJson(const std::string& slug);

/** GET /api/docs/:slug/:name → body or nullopt */
std::optional<Json::Value> ReadFileJson(const std::string& slug,
                                        const std::string& name);

}  // namespace mystabx::docs

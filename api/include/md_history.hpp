#pragma once

#include <filesystem>

namespace mystabx::md {

// GET /api/md/history and /md/history — same payload as Python md.history_cli
// (Hive Parquet, then SQLite/CSV). server_api does not link Arrow or Thost;
// a worker thread pipes to Python so the Drogon loop stays unblocked.
void RegisterMdHistoryRoutes(const std::filesystem::path& repo_root);

// Stop the worker and fail queued jobs. Safe to call more than once.
void ShutdownMdHistory();

}  // namespace mystabx::md

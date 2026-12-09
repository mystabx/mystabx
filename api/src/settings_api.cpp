#include "settings_api.hpp"

#include <drogon/drogon.h>

#include <array>
#include <cstdio>
#include <cstdlib>
#include <string>
#include <sys/wait.h>

namespace mystabx {
namespace {

bool AllowedWhich(const std::string& which) {
  return which == "catalog" || which == "environments" || which == "data-sources";
}

std::string ShellQuote(const std::string& s) {
  std::string out;
  out.push_back('\'');
  for (char ch : s) {
    if (ch == '\'') {
      out += "'\\''";
    } else {
      out.push_back(ch);
    }
  }
  out.push_back('\'');
  return out;
}

bool UnsafePython(const std::string& py) {
  return py.empty() ||
         py.find_first_of(" \t\n\r\"';|&$`<>\\") != std::string::npos;
}

struct CatalogRun {
  int exit_code = 1;
  std::string body;
};

CatalogRun RunCatalog(const std::filesystem::path& repo_root,
                      const std::string& which) {
  CatalogRun out;
  if (!AllowedWhich(which)) {
    out.body =
        R"({"ok":false,"code":"bad_section","message":"unknown settings section"})";
    return out;
  }
  const auto script = repo_root / "api" / "settings_catalog.py";
  std::error_code ec;
  if (!std::filesystem::is_regular_file(script, ec)) {
    out.body =
        R"({"ok":false,"code":"settings_catalog_missing","message":"settings catalog script missing"})";
    return out;
  }
  const char* py_env = std::getenv("MYSTABX_PYTHON");
  std::string py = (py_env && py_env[0] && !UnsafePython(py_env)) ? py_env : "python3";
  const std::string cmd =
      py + " " + ShellQuote(script.string()) + " " + which;
  FILE* pipe = popen(cmd.c_str(), "r");
  if (!pipe) {
    out.body =
        R"({"ok":false,"code":"settings_catalog_failed","message":"failed to run settings catalog"})";
    return out;
  }
  std::array<char, 4096> chunk{};
  while (fgets(chunk.data(), static_cast<int>(chunk.size()), pipe) != nullptr) {
    out.body.append(chunk.data());
    if (out.body.size() > 512 * 1024) {
      break;
    }
  }
  const int rc = pclose(pipe);
  if (WIFEXITED(rc)) {
    out.exit_code = WEXITSTATUS(rc);
  } else {
    out.exit_code = 1;
  }
  if (out.body.empty()) {
    out.body =
        R"({"ok":false,"code":"settings_catalog_failed","message":"empty settings catalog"})";
    out.exit_code = 1;
  }
  return out;
}

void SendRawJson(std::function<void(const drogon::HttpResponsePtr&)> cb,
                 int http,
                 const std::string& body) {
  auto resp = drogon::HttpResponse::newHttpResponse();
  resp->setStatusCode(static_cast<drogon::HttpStatusCode>(http));
  resp->setContentTypeCode(drogon::CT_APPLICATION_JSON);
  resp->addHeader("Cache-Control", "no-store");
  resp->setBody(body);
  cb(resp);
}

}  // namespace

void RegisterSettingsRoutes(const std::filesystem::path& repo_root) {
  auto bind = [repo_root](const std::string& which) {
    return [repo_root, which](
               const drogon::HttpRequestPtr&,
               std::function<void(const drogon::HttpResponsePtr&)>&& cb) {
      const CatalogRun run = RunCatalog(repo_root, which);
      const int http = run.exit_code == 0 ? 200 : 500;
      SendRawJson(std::move(cb), http, run.body);
    };
  };
  drogon::app().registerHandler("/api/settings/catalog", bind("catalog"),
                                {drogon::Get});
  drogon::app().registerHandler("/api/settings/environments", bind("environments"),
                                {drogon::Get});
  drogon::app().registerHandler("/api/settings/data-sources", bind("data-sources"),
                                {drogon::Get});
}

}  // namespace mystabx

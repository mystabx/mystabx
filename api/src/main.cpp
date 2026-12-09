// server_api — thin Drogon REST + WebSocket (architecture v0.6.x).
// No CTP / Thost headers. Market ticks via MdBridge (md-feed pipe or mock).

#include "docs_api.hpp"
#include "md_bridge.hpp"
#include "md_history.hpp"
#include "md_ws.hpp"
#include "settings_api.hpp"

#include <drogon/drogon.h>

#include <cstdlib>
#include <filesystem>
#include <iostream>
#include <string>

namespace {

constexpr const char* kVersion = "0.6.6";
constexpr const char* kEnv = "sim";

void PrintUsage(const char* argv0) {
  std::cerr << "Usage: " << argv0
            << " [--host 127.0.0.1] [--port 8080]\n"
               "Thin REST + WebSocket API. No CTP linkage.\n";
}

bool ParseArgs(int argc, char** argv, std::string& host, int& port) {
  for (int i = 1; i < argc; ++i) {
    const std::string a = argv[i];
    auto need = [&](std::string& dest) -> bool {
      if (i + 1 >= argc) {
        return false;
      }
      dest = argv[++i];
      return true;
    };
    if (a == "--host") {
      if (!need(host)) {
        return false;
      }
    } else if (a == "--port") {
      std::string raw;
      if (!need(raw)) {
        return false;
      }
      port = std::atoi(raw.c_str());
      if (port <= 0 || port > 65535) {
        return false;
      }
    } else if (a == "-h" || a == "--help") {
      PrintUsage(argv[0]);
      std::exit(0);
    } else {
      std::cerr << "unknown arg: " << a << "\n";
      return false;
    }
  }
  if (const char* h = std::getenv("MYSTABX_API_HOST")) {
    if (h[0]) {
      host = h;
    }
  }
  if (const char* p = std::getenv("MYSTABX_API_PORT")) {
    if (p[0]) {
      port = std::atoi(p);
    }
  }
  return true;
}

Json::Value HealthJson(mystabx::MdRuntime& rt) {
  Json::Value j(Json::objectValue);
  j["ok"] = true;
  j["service"] = "mystabx-api";
  j["impl"] = "server_api";
  j["version"] = kVersion;
  j["env"] = kEnv;
  j["note"] = "Thin Drogon REST+WS; CTP stays in mystabx-md-feed";
  if (rt.bridge) {
    j["md"] = rt.bridge->status_json();
    // Badge env from hongyuan env_mode / trading_env (CTP sim ≠ 实盘).
    j["env"] = rt.bridge->trading_env();
  }
  return j;
}

}  // namespace

int main(int argc, char** argv) {
  std::string host = "127.0.0.1";
  int port = 8080;
  if (!ParseArgs(argc, argv, host, port)) {
    PrintUsage(argv[0]);
    return 2;
  }

  mystabx::MdRuntime runtime;
  runtime.bridge = std::make_unique<mystabx::md::MdBridge>(runtime.bus);
  runtime.bridge->start();
  mystabx::SetMdRuntime(&runtime);
  const auto repo_root = runtime.bridge ? runtime.bridge->settings().repo_root
                                        : std::filesystem::path{};
  mystabx::md::RegisterMdHistoryRoutes(repo_root);
  mystabx::RegisterSettingsRoutes(repo_root);

  drogon::app().setLogLevel(trantor::Logger::kWarn);
  drogon::app().addListener(host, static_cast<uint16_t>(port));

  drogon::app().registerHandler(
      "/api/health",
      [&runtime](const drogon::HttpRequestPtr&,
                 std::function<void(const drogon::HttpResponsePtr&)>&& cb) {
        auto resp = drogon::HttpResponse::newHttpJsonResponse(HealthJson(runtime));
        resp->addHeader("Cache-Control", "no-store");
        cb(resp);
      },
      {drogon::Get});

  drogon::app().registerHandler(
      "/health",
      [&runtime](const drogon::HttpRequestPtr&,
                 std::function<void(const drogon::HttpResponsePtr&)>&& cb) {
        auto resp = drogon::HttpResponse::newHttpJsonResponse(HealthJson(runtime));
        resp->addHeader("Cache-Control", "no-store");
        cb(resp);
      },
      {drogon::Get});

  drogon::app().registerHandler(
      "/api/md",
      [&runtime](const drogon::HttpRequestPtr&,
                 std::function<void(const drogon::HttpResponsePtr&)>&& cb) {
        Json::Value j(Json::objectValue);
        j["service"] = "mystabx-md";
        const auto corn =
            runtime.bridge ? runtime.bridge->settings().corn_main : "c2705";
        j["ws"] = "/ws/md?inst=" + corn;
        j["corn_main"] = corn;
        if (runtime.bridge) {
          j["status"] = runtime.bridge->status_json();
        }
        Json::Value contract(Json::objectValue);
        contract["envelope"] = "type/env/seq/data";
        contract["types"] = "hello|tick|pong";
        j["history"] = "/api/md/history?symbol=&period=1m";
        j["contract"] = contract;
        auto resp = drogon::HttpResponse::newHttpJsonResponse(j);
        resp->addHeader("Cache-Control", "no-store");
        cb(resp);
      },
      {drogon::Get});

  drogon::app().registerHandler(
      "/api/docs",
      [](const drogon::HttpRequestPtr&,
         std::function<void(const drogon::HttpResponsePtr&)>&& cb) {
        auto resp =
            drogon::HttpResponse::newHttpJsonResponse(mystabx::docs::ListCountsJson());
        resp->addHeader("Cache-Control", "no-store");
        cb(resp);
      },
      {drogon::Get});

  drogon::app().registerHandler(
      "/api/docs/{slug}",
      [](const drogon::HttpRequestPtr& req,
         std::function<void(const drogon::HttpResponsePtr&)>&& cb,
         const std::string& slug) {
        auto listed = mystabx::docs::ListFilesJson(slug);
        if (!listed) {
          Json::Value err(Json::objectValue);
          err["ok"] = false;
          err["error"] = "unknown_slug";
          err["slug"] = slug;
          auto resp = drogon::HttpResponse::newHttpJsonResponse(err);
          resp->setStatusCode(drogon::k404NotFound);
          resp->addHeader("Cache-Control", "no-store");
          cb(resp);
          return;
        }
        (void)req;
        auto resp = drogon::HttpResponse::newHttpJsonResponse(*listed);
        resp->addHeader("Cache-Control", "no-store");
        cb(resp);
      },
      {drogon::Get});

  drogon::app().registerHandler(
      "/api/docs/{slug}/{name}",
      [](const drogon::HttpRequestPtr& req,
         std::function<void(const drogon::HttpResponsePtr&)>&& cb,
         const std::string& slug,
         const std::string& name) {
        auto body = mystabx::docs::ReadFileJson(slug, name);
        if (!body) {
          Json::Value err(Json::objectValue);
          err["ok"] = false;
          err["error"] = "not_found";
          err["slug"] = slug;
          err["name"] = name;
          auto resp = drogon::HttpResponse::newHttpJsonResponse(err);
          resp->setStatusCode(drogon::k404NotFound);
          resp->addHeader("Cache-Control", "no-store");
          cb(resp);
          return;
        }
        (void)req;
        auto resp = drogon::HttpResponse::newHttpJsonResponse(*body);
        resp->addHeader("Cache-Control", "no-store");
        cb(resp);
      },
      {drogon::Get});

  drogon::app().registerHandler(
      "/",
      [&runtime](const drogon::HttpRequestPtr&,
                 std::function<void(const drogon::HttpResponsePtr&)>&& cb) {
        Json::Value j(Json::objectValue);
        j["service"] = "mystabx-api";
        j["impl"] = "server_api";
        j["health"] = "/api/health";
        j["settings"] = "/api/settings/catalog";
        const auto corn =
            runtime.bridge ? runtime.bridge->settings().corn_main : "c2705";
        j["md_ws"] = "/ws/md?inst=" + corn;
        auto resp = drogon::HttpResponse::newHttpJsonResponse(j);
        cb(resp);
      },
      {drogon::Get});

  // CORS for local Vite direct hits (proxy is preferred).
  drogon::app().registerPreRoutingAdvice(
      [](const drogon::HttpRequestPtr& req,
         drogon::AdviceCallback&& cb,
         drogon::AdviceChainCallback&& ccb) {
        const auto origin = req->getHeader("Origin");
        auto allow = [&](const drogon::HttpResponsePtr& resp) {
          if (origin.rfind("http://127.0.0.1:", 0) == 0 ||
              origin.rfind("http://localhost:", 0) == 0) {
            resp->addHeader("Access-Control-Allow-Origin", origin);
            resp->addHeader("Vary", "Origin");
          }
        };
        if (req->method() == drogon::Options) {
          auto resp = drogon::HttpResponse::newHttpResponse();
          resp->setStatusCode(drogon::k204NoContent);
          allow(resp);
          resp->addHeader("Access-Control-Allow-Methods", "GET, OPTIONS");
          resp->addHeader("Access-Control-Allow-Headers", "Content-Type");
          cb(resp);
          return;
        }
        // Continue; attach CORS on the way out via post-handling if needed.
        (void)allow;
        ccb();
      });

  std::cerr << "[server_api] listening http://" << host << ":" << port
            << "/  health=/api/health  md_ws=/ws/md?inst="
            << (runtime.bridge ? runtime.bridge->settings().corn_main : "c2705")
            << "  md_mode=" << (runtime.bridge ? runtime.bridge->mode() : "?")
            << "\n";

  drogon::app().setIntSignalHandler([&runtime]() {
    std::cerr << "\n[server_api] shutdown\n";
    if (runtime.bridge) {
      runtime.bridge->stop();
    }
    mystabx::md::ShutdownMdHistory();
    drogon::app().quit();
  });

  drogon::app().run();
  if (runtime.bridge) {
    runtime.bridge->stop();
  }
  mystabx::md::ShutdownMdHistory();
  mystabx::SetMdRuntime(nullptr);
  return 0;
}

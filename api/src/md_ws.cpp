#include "md_ws.hpp"

#include <json/json.h>

#include <chrono>
#include <string>

namespace mystabx {
namespace {

MdRuntime* g_rt = nullptr;

Json::Value Envelope(const std::string& type, const Json::Value& data,
                     Json::UInt64 seq = 0) {
  Json::Value env(Json::objectValue);
  env["type"] = type;
  // Matches /api/health: mock ⇒ sim; CTP ⇒ hongyuan env_mode / trading_env.
  std::string run_env = "sim";
  if (g_rt && g_rt->bridge) {
    run_env = g_rt->bridge->trading_env();
  }
  env["env"] = run_env;
  if (seq > 0) {
    env["seq"] = seq;
  }
  env["data"] = data;
  return env;
}

std::string Dump(const Json::Value& v) {
  Json::StreamWriterBuilder b;
  b["indentation"] = "";
  b["emitUTF8"] = true;
  return Json::writeString(b, v);
}

}  // namespace

MdRuntime& GetMdRuntime() {
  if (!g_rt) {
    throw std::runtime_error("MdRuntime not initialized");
  }
  return *g_rt;
}

void SetMdRuntime(MdRuntime* rt) { g_rt = rt; }

void MdWsController::handleNewConnection(
    const drogon::HttpRequestPtr& req,
    const drogon::WebSocketConnectionPtr& conn) {
  auto& rt = GetMdRuntime();
  auto* bridge = rt.bridge.get();
  if (!bridge) {
    conn->shutdown();
    return;
  }

  const auto raw_inst = req->getParameter("inst");
  auto instruments =
      md::ParseInstList(raw_inst, bridge->settings().default_inst);
  instruments.insert(bridge->settings().corn_main);
  bridge->ensure_instruments(instruments);

  ConnState st;
  st.instruments = instruments;
  std::unordered_set<std::string> lower_instruments;
  lower_instruments.reserve(instruments.size());
  for (const auto& inst : instruments) {
    lower_instruments.insert(md::AsciiLower(inst));
  }

  // Snapshot + hello first.
  {
    Json::Value hello(Json::objectValue);
    hello["ok"] = true;
    hello["mode"] = bridge->mode();
    hello["note"] = bridge->note();
    hello["corn_main"] = bridge->settings().corn_main;
    Json::Value inst_arr(Json::arrayValue);
    for (const auto& i : instruments) {
      inst_arr.append(i);
    }
    hello["inst"] = inst_arr;
    conn->send(Dump(Envelope("hello", hello)));
  }
  for (const auto& tick : rt.bus.latest(instruments)) {
    const auto seq = tick.get("seq", 0).asUInt64();
    conn->send(Dump(Envelope("tick", tick, seq)));
  }

  const auto weak = std::weak_ptr(conn);
  st.sub_id = rt.bus.subscribe(
      [weak, lower_instruments](const Json::Value& tick) {
        auto c = weak.lock();
        if (!c || !c->connected()) {
          return;
        }
        const auto inst = tick.get("inst", "").asString();
        if (lower_instruments.count(md::AsciiLower(inst)) == 0) {
          return;
        }
        const auto seq = tick.get("seq", 0).asUInt64();
        c->send(Dump(Envelope("tick", tick, seq)));
      });

  {
    std::lock_guard<std::mutex> lock(mu_);
    conns_[conn] = std::move(st);
  }
}

void MdWsController::handleNewMessage(
    const drogon::WebSocketConnectionPtr& conn, std::string&& message,
    const drogon::WebSocketMessageType& type) {
  if (type != drogon::WebSocketMessageType::Text) {
    return;
  }
  // Optional client ping: {"type":"ping"} → {"type":"pong"}
  Json::Value msg;
  JSONCPP_STRING errs;
  Json::CharReaderBuilder b;
  std::unique_ptr<Json::CharReader> reader(b.newCharReader());
  if (!reader->parse(message.data(), message.data() + message.size(), &msg,
                     &errs) ||
      !msg.isObject()) {
    return;
  }
  if (msg.get("type", "").asString() == "ping") {
    Json::Value data(Json::objectValue);
    data["t"] = static_cast<Json::Int64>(
        std::chrono::duration_cast<std::chrono::seconds>(
            std::chrono::steady_clock::now().time_since_epoch())
            .count());
    conn->send(Dump(Envelope("pong", data)));
  }
}

void MdWsController::handleConnectionClosed(
    const drogon::WebSocketConnectionPtr& conn) {
  int sub_id = -1;
  {
    std::lock_guard<std::mutex> lock(mu_);
    auto it = conns_.find(conn);
    if (it != conns_.end()) {
      sub_id = it->second.sub_id;
      conns_.erase(it);
    }
  }
  if (sub_id >= 0) {
    GetMdRuntime().bus.unsubscribe(sub_id);
  }
}

}  // namespace mystabx

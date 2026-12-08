#pragma once

#include "md_bridge.hpp"
#include "md_bus.hpp"

#include <drogon/WebSocketController.h>

#include <memory>
#include <mutex>
#include <unordered_map>
#include <unordered_set>

namespace mystabx {

// Shared MD state for REST + WebSocket (owned by main).
struct MdRuntime {
  md::TickBus bus;
  std::unique_ptr<md::MdBridge> bridge;
};

MdRuntime& GetMdRuntime();
void SetMdRuntime(MdRuntime* rt);

class MdWsController : public drogon::WebSocketController<MdWsController> {
 public:
  void handleNewMessage(const drogon::WebSocketConnectionPtr&,
                        std::string&&,
                        const drogon::WebSocketMessageType&) override;
  void handleNewConnection(const drogon::HttpRequestPtr&,
                           const drogon::WebSocketConnectionPtr&) override;
  void handleConnectionClosed(
      const drogon::WebSocketConnectionPtr&) override;

  WS_PATH_LIST_BEGIN
  WS_PATH_ADD("/ws/md");
  WS_PATH_ADD("/ws");
  WS_PATH_LIST_END

 private:
  struct ConnState {
    int sub_id = -1;
    std::unordered_set<std::string> instruments;
  };

  std::mutex mu_;
  std::unordered_map<drogon::WebSocketConnectionPtr, ConnState> conns_;
};

}  // namespace mystabx

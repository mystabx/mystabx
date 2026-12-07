#pragma once

#include <cstddef>
#include <mutex>
#include <optional>
#include <queue>
#include <string>

namespace mystabx::gateway {

struct CallbackEvent {
  std::string kind;
  std::string payload;
};

/// CTP callback path: copy into queue and return immediately (R2).
class CallbackQueue {
 public:
  void enqueue(CallbackEvent event);
  std::optional<CallbackEvent> try_dequeue();
  std::size_t size() const;

 private:
  mutable std::mutex mu_;
  std::queue<CallbackEvent> q_;
};

}  // namespace mystabx::gateway

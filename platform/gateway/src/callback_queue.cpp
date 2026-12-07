#include "mystabx/gateway/callback_queue.hpp"

namespace mystabx::gateway {

void CallbackQueue::enqueue(CallbackEvent event) {
  std::lock_guard lock(mu_);
  q_.push(std::move(event));
}

std::optional<CallbackEvent> CallbackQueue::try_dequeue() {
  std::lock_guard lock(mu_);
  if (q_.empty()) {
    return std::nullopt;
  }
  auto event = std::move(q_.front());
  q_.pop();
  return event;
}

std::size_t CallbackQueue::size() const {
  std::lock_guard lock(mu_);
  return q_.size();
}

}  // namespace mystabx::gateway

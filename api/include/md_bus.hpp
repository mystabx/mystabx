#pragma once

#include <cctype>
#include <functional>
#include <mutex>
#include <optional>
#include <string>
#include <unordered_map>
#include <unordered_set>
#include <vector>

#include <json/json.h>

namespace mystabx::md {

inline std::string AsciiLower(std::string s) {
  for (char& c : s) {
    c = static_cast<char>(std::tolower(static_cast<unsigned char>(c)));
  }
  return s;
}

// Thread-safe tick fan-out for WebSocket subscribers (no CTP types).
class TickBus {
 public:
  using Subscriber = std::function<void(const Json::Value&)>;

  uint64_t publish(Json::Value tick);
  std::vector<Json::Value> latest(
      const std::unordered_set<std::string>& instruments) const;
  int subscribe(Subscriber cb);
  void unsubscribe(int id);
  int subscriber_count() const;

 private:
  mutable std::mutex mu_;
  uint64_t seq_ = 0;
  std::unordered_map<std::string, Json::Value> latest_;
  std::unordered_map<int, Subscriber> subs_;
  int next_sub_id_ = 1;
};

std::unordered_set<std::string> ParseInstList(const std::string& raw,
                                              const std::string& fallback);

}  // namespace mystabx::md

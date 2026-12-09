#include "md_bus.hpp"

namespace mystabx::md {

uint64_t TickBus::publish(Json::Value tick) {
  const std::string inst = tick.get("inst", "").asString();
  if (inst.empty()) {
    return 0;
  }
  std::vector<Subscriber> snapshot;
  uint64_t seq = 0;
  {
    std::lock_guard<std::mutex> lock(mu_);
    seq_ += 1;
    seq = seq_;
    tick["seq"] = static_cast<Json::UInt64>(seq);
    latest_[inst] = tick;
    snapshot.reserve(subs_.size());
    for (auto& [_, cb] : subs_) {
      snapshot.push_back(cb);
    }
  }
  for (auto& cb : snapshot) {
    if (cb) {
      cb(tick);
    }
  }
  return seq;
}

std::vector<Json::Value> TickBus::latest(
    const std::unordered_set<std::string>& instruments) const {
  std::lock_guard<std::mutex> lock(mu_);
  std::vector<Json::Value> out;
  out.reserve(instruments.size());
  for (const auto& inst : instruments) {
    const Json::Value* found = nullptr;
    auto it = latest_.find(inst);
    if (it != latest_.end()) {
      found = &it->second;
    } else {
      const auto key = AsciiLower(inst);
      for (const auto& kv : latest_) {
        if (AsciiLower(kv.first) == key) {
          found = &kv.second;
          break;
        }
      }
    }
    if (found) {
      out.push_back(*found);
    }
  }
  return out;
}

int TickBus::subscribe(Subscriber cb) {
  std::lock_guard<std::mutex> lock(mu_);
  const int id = next_sub_id_++;
  subs_[id] = std::move(cb);
  return id;
}

void TickBus::unsubscribe(int id) {
  std::lock_guard<std::mutex> lock(mu_);
  subs_.erase(id);
}

int TickBus::subscriber_count() const {
  std::lock_guard<std::mutex> lock(mu_);
  return static_cast<int>(subs_.size());
}

std::unordered_set<std::string> ParseInstList(const std::string& raw,
                                              const std::string& fallback) {
  std::string text = raw;
  while (!text.empty() && (text.back() == ' ' || text.back() == '\t')) {
    text.pop_back();
  }
  size_t start = 0;
  while (start < text.size() && (text[start] == ' ' || text[start] == '\t')) {
    ++start;
  }
  text = text.substr(start);
  if (text.empty()) {
    text = fallback;
  }
  std::unordered_set<std::string> out;
  std::string cur;
  for (char c : text) {
    if (c == ',' || c == ';') {
      if (!cur.empty()) {
        out.insert(cur);
        cur.clear();
      }
    } else if (c != ' ' && c != '\t') {
      cur.push_back(c);
    }
  }
  if (!cur.empty()) {
    out.insert(cur);
  }
  return out;
}

}  // namespace mystabx::md

// mystabx-md-feed — CTP MdApi → JSONL stdout for server_api / Python MD bridge.
// Built only when MYSTABX_WITH_CTP=ON and SDK libs are present.
//
// CTP callbacks only copy a POD into a bounded ring (drop oldest). A writer
// thread emits one JSON object per line. Extra subscriptions arrive on stdin:
//   sub rb2705,c2705

#include "ThostFtdcMdApi.h"

#include <atomic>
#include <array>
#include <cctype>
#include <cerrno>
#include <chrono>
#include <condition_variable>
#include <cmath>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <iostream>
#include <mutex>
#include <sstream>
#include <string>
#include <thread>
#include <unordered_set>
#include <vector>

#include <fcntl.h>
#include <poll.h>
#include <unistd.h>

namespace {

constexpr std::size_t kQuoteCap = 4096;

bool ValidPrice(double v) {
  if (!std::isfinite(v)) {
    return false;
  }
  if (std::fabs(v) > 1e20) {
    return false;
  }
  return true;
}

std::string JsonNumber(double v) {
  if (!ValidPrice(v)) {
    return "null";
  }
  std::ostringstream oss;
  oss.setf(std::ios::fixed);
  oss.precision(6);
  oss << v;
  std::string s = oss.str();
  while (s.size() > 1 && s.find('.') != std::string::npos && s.back() == '0') {
    s.pop_back();
  }
  if (!s.empty() && s.back() == '.') {
    s.pop_back();
  }
  return s.empty() ? "null" : s;
}

void CopyField(char* dest, std::size_t n, const char* src) {
  if (n == 0) {
    return;
  }
  dest[0] = '\0';
  if (!src) {
    return;
  }
  std::size_t i = 0;
  for (; i + 1 < n && src[i] != '\0'; ++i) {
    dest[i] = src[i];
  }
  dest[i] = '\0';
  while (i > 0 && dest[i - 1] == ' ') {
    dest[--i] = '\0';
  }
}

std::string JsonString(const char* s) {
  std::string out = "\"";
  if (s) {
    for (const char* p = s; *p; ++p) {
      if (*p == '"' || *p == '\\') {
        out.push_back('\\');
      }
      if (static_cast<unsigned char>(*p) >= 0x20) {
        out.push_back(*p);
      }
    }
  }
  out.push_back('"');
  return out;
}

std::string IsoNow() {
  using clock = std::chrono::system_clock;
  const auto now = clock::now();
  const auto ms = std::chrono::duration_cast<std::chrono::milliseconds>(
                      now.time_since_epoch()) %
                  1000;
  std::time_t t = clock::to_time_t(now);
  std::tm tm{};
#if defined(_WIN32)
  gmtime_s(&tm, &t);
#else
  gmtime_r(&t, &tm);
#endif
  char buf[64];
  std::snprintf(buf, sizeof(buf), "%04d-%02d-%02dT%02d:%02d:%02d.%03lldZ",
                tm.tm_year + 1900, tm.tm_mon + 1, tm.tm_mday, tm.tm_hour,
                tm.tm_min, tm.tm_sec, static_cast<long long>(ms.count()));
  return buf;
}

bool UpperExchange(const std::string& letters_upper) {
  static const char* kUpper[] = {
      "IF", "IH", "IC", "IM", "TS", "TF", "TL", "T",  "SR", "CF", "TA",
      "MA", "OI", "RM", "FG", "SA", "UR", "PF", "PK", "CJ", "AP", "SM",
      "SF", "ZC", "WH", "PM", "RI", "LR", "JR", "CY", "PX", "SH", "PR",
      "PL", nullptr};
  for (const char** p = kUpper; *p; ++p) {
    if (letters_upper == *p) {
      return true;
    }
  }
  return false;
}

std::string CanonicalInst(std::string in) {
  while (!in.empty() && (in.back() == ' ' || in.back() == '\r' || in.back() == '\t')) {
    in.pop_back();
  }
  std::size_t b = 0;
  while (b < in.size() && (in[b] == ' ' || in[b] == '\t')) {
    ++b;
  }
  if (b > 0) {
    in = in.substr(b);
  }
  std::string letters;
  std::string digits;
  for (unsigned char c : in) {
    if (std::isalpha(c)) {
      letters.push_back(static_cast<char>(c));
    } else if (std::isdigit(c)) {
      digits.push_back(static_cast<char>(c));
    }
  }
  if (letters.empty()) {
    return in;
  }
  std::string up = letters;
  for (char& c : up) {
    c = static_cast<char>(std::toupper(static_cast<unsigned char>(c)));
  }
  std::string out;
  if (UpperExchange(up)) {
    out = up;
  } else {
    for (char c : letters) {
      out.push_back(static_cast<char>(std::tolower(static_cast<unsigned char>(c))));
    }
  }
  out += digits;
  return out;
}

std::vector<std::string> SplitInsts(const std::string& raw) {
  std::vector<std::string> out;
  std::string cur;
  for (char c : raw) {
    if (c == ',' || c == ';' || c == ' ' || c == '\t' || c == '\r') {
      if (!cur.empty()) {
        out.push_back(CanonicalInst(cur));
        cur.clear();
      }
    } else {
      cur.push_back(c);
    }
  }
  if (!cur.empty()) {
    out.push_back(CanonicalInst(cur));
  }
  return out;
}

struct QuotePod {
  char inst[32];
  char update_time[16];
  char trading_day[16];
  double last;
  double open;
  double high;
  double low;
  double bid[5];
  double ask[5];
  int bid_vol[5];
  int ask_vol[5];
  int volume;
  double oi;
  double turnover;
  double avg;
  double pre_settle;
  double pre_close;
  double settle;
  double upper;
  double lower;
  int update_ms;
};

class QuoteQueue {
 public:
  void Push(const QuotePod& pod) {
    {
      std::lock_guard<std::mutex> lock(mu_);
      if (stop_) {
        return;
      }
      if (tail_ - head_ >= kQuoteCap) {
        ++head_;
        ++drops_;
      }
      ring_[tail_ % kQuoteCap] = pod;
      ++tail_;
    }
    cv_.notify_one();
  }

  bool Pop(QuotePod* out, std::uint64_t* drops) {
    std::unique_lock<std::mutex> lock(mu_);
    cv_.wait(lock, [&] { return stop_ || tail_ != head_; });
    if (tail_ == head_) {
      return false;
    }
    *out = ring_[head_ % kQuoteCap];
    ++head_;
    if (drops) {
      *drops = drops_;
    }
    return true;
  }

  void Stop() {
    {
      std::lock_guard<std::mutex> lock(mu_);
      stop_ = true;
    }
    cv_.notify_all();
  }

 private:
  std::mutex mu_;
  std::condition_variable cv_;
  std::array<QuotePod, kQuoteCap> ring_{};
  std::uint64_t head_ = 0;
  std::uint64_t tail_ = 0;
  std::uint64_t drops_ = 0;
  bool stop_ = false;
};

struct Args {
  std::string front;
  std::string broker;
  std::string user;
  std::string password;
  std::string flow = "./data/ctp/hongyuan";
  std::vector<std::string> instruments;
};

void PrintUsage(const char* argv0) {
  std::cerr
      << "Usage: " << argv0
      << " --front tcp://host:port --broker 3070 --inst c2705[,rb2705] "
         "[--flow DIR]\n"
         "Credentials: prefer env MYSTABX_CTP_USER / MYSTABX_CTP_PASSWORD "
         "(avoid --user/--password so secrets stay off argv/ps).\n"
         "stdin: `sub inst[,inst]` adds subscriptions after login.\n";
}

bool ParseArgs(int argc, char** argv, Args& out) {
  for (int i = 1; i < argc; ++i) {
    const std::string a = argv[i];
    auto need = [&](std::string& dest) -> bool {
      if (i + 1 >= argc) {
        return false;
      }
      dest = argv[++i];
      return true;
    };
    if (a == "--front") {
      if (!need(out.front)) {
        return false;
      }
    } else if (a == "--broker") {
      if (!need(out.broker)) {
        return false;
      }
    } else if (a == "--user") {
      if (!need(out.user)) {
        return false;
      }
    } else if (a == "--password") {
      if (!need(out.password)) {
        return false;
      }
    } else if (a == "--flow") {
      if (!need(out.flow)) {
        return false;
      }
    } else if (a == "--inst") {
      std::string raw;
      if (!need(raw)) {
        return false;
      }
      out.instruments = SplitInsts(raw);
    } else if (a == "-h" || a == "--help") {
      PrintUsage(argv[0]);
      std::exit(0);
    } else {
      std::cerr << "unknown arg: " << a << "\n";
      return false;
    }
  }
  if (const char* u = std::getenv("MYSTABX_CTP_USER")) {
    if (u[0] != '\0') {
      out.user = u;
    }
  }
  if (const char* p = std::getenv("MYSTABX_CTP_PASSWORD")) {
    if (p[0] != '\0') {
      out.password = p;
    }
  }
  return !out.front.empty() && !out.broker.empty() && !out.user.empty() &&
         !out.password.empty() && !out.instruments.empty();
}

class MdFeedSpi final : public CThostFtdcMdSpi {
 public:
  MdFeedSpi(CThostFtdcMdApi* api, Args args, QuoteQueue* queue)
      : api_(api), args_(std::move(args)), queue_(queue) {}

  void OnFrontConnected() override {
    std::cerr << "[mystabx-md-feed] front connected, login...\n";
    CThostFtdcReqUserLoginField req{};
    std::snprintf(req.BrokerID, sizeof(req.BrokerID), "%s", args_.broker.c_str());
    std::snprintf(req.UserID, sizeof(req.UserID), "%s", args_.user.c_str());
    std::snprintf(req.Password, sizeof(req.Password), "%s", args_.password.c_str());
    api_->ReqUserLogin(&req, ++req_id_);
  }

  void OnFrontDisconnected(int reason) override {
    ready_.store(false);
    std::cerr << "[mystabx-md-feed] front disconnected reason=" << reason << "\n";
  }

  void OnRspUserLogin(CThostFtdcRspUserLoginField* /*login*/,
                      CThostFtdcRspInfoField* info, int /*requestId*/,
                      bool /*isLast*/) override {
    if (info && info->ErrorID != 0) {
      std::cerr << "[mystabx-md-feed] login failed id=" << info->ErrorID << "\n";
      failed_.store(true);
      return;
    }
    std::cerr << "[mystabx-md-feed] login ok, subscribe...\n";
    std::vector<std::string> pending;
    {
      std::lock_guard<std::mutex> lock(sub_mu_);
      ready_.store(true);
      pending = args_.instruments;
      pending.insert(pending.end(), queued_.begin(), queued_.end());
      queued_.clear();
    }
    Subscribe(pending);
  }

  void OnRspSubMarketData(CThostFtdcSpecificInstrumentField* inst,
                          CThostFtdcRspInfoField* info, int /*requestId*/,
                          bool /*isLast*/) override {
    if (info && info->ErrorID != 0) {
      std::cerr << "[mystabx-md-feed] subscribe failed id=" << info->ErrorID << "\n";
      return;
    }
    if (inst && inst->InstrumentID[0]) {
      std::cerr << "[mystabx-md-feed] subscribed " << inst->InstrumentID << "\n";
    }
  }

  void OnRtnDepthMarketData(CThostFtdcDepthMarketDataField* data) override {
    if (!data || !queue_) {
      return;
    }
    QuotePod pod{};
    CopyField(pod.inst, sizeof(pod.inst), data->InstrumentID);
    if (pod.inst[0] == '\0') {
      return;
    }
    pod.last = data->LastPrice;
    pod.open = data->OpenPrice;
    pod.high = data->HighestPrice;
    pod.low = data->LowestPrice;
    pod.pre_settle = data->PreSettlementPrice;
    pod.pre_close = data->PreClosePrice;
    pod.settle = data->SettlementPrice;
    pod.upper = data->UpperLimitPrice;
    pod.lower = data->LowerLimitPrice;
    pod.turnover = data->Turnover;
    pod.avg = data->AveragePrice;
    pod.oi = data->OpenInterest;
    pod.volume = data->Volume;
    pod.update_ms = data->UpdateMillisec;
    const double bids[5] = {data->BidPrice1, data->BidPrice2, data->BidPrice3,
                            data->BidPrice4, data->BidPrice5};
    const double asks[5] = {data->AskPrice1, data->AskPrice2, data->AskPrice3,
                            data->AskPrice4, data->AskPrice5};
    const int bid_vol[5] = {data->BidVolume1, data->BidVolume2, data->BidVolume3,
                            data->BidVolume4, data->BidVolume5};
    const int ask_vol[5] = {data->AskVolume1, data->AskVolume2, data->AskVolume3,
                            data->AskVolume4, data->AskVolume5};
    for (int i = 0; i < 5; ++i) {
      pod.bid[i] = bids[i];
      pod.ask[i] = asks[i];
      pod.bid_vol[i] = bid_vol[i];
      pod.ask_vol[i] = ask_vol[i];
    }
    CopyField(pod.update_time, sizeof(pod.update_time), data->UpdateTime);
    CopyField(pod.trading_day, sizeof(pod.trading_day), data->TradingDay);
    queue_->Push(pod);
  }

  void OnRspError(CThostFtdcRspInfoField* info, int /*requestId*/,
                  bool /*isLast*/) override {
    if (info && info->ErrorID != 0) {
      std::cerr << "[mystabx-md-feed] rsp error id=" << info->ErrorID << "\n";
    }
  }

  void RequestSub(const std::string& csv) {
    const auto ids = SplitInsts(csv);
    if (ids.empty()) {
      return;
    }
    if (!ready_.load()) {
      std::lock_guard<std::mutex> lock(sub_mu_);
      if (!ready_.load()) {
        queued_.insert(queued_.end(), ids.begin(), ids.end());
        return;
      }
    }
    Subscribe(ids);
  }

  bool Failed() const { return failed_.load(); }

 private:
  void Subscribe(const std::vector<std::string>& ids) {
    std::vector<std::string> fresh;
    {
      std::lock_guard<std::mutex> lock(sub_mu_);
      for (const auto& id : ids) {
        if (id.empty()) {
          continue;
        }
        if (seen_.insert(id).second) {
          fresh.push_back(id);
        }
      }
    }
    if (fresh.empty() || !api_) {
      return;
    }
    std::vector<char*> ptrs;
    ptrs.reserve(fresh.size());
    for (auto& s : fresh) {
      ptrs.push_back(s.data());
    }
    std::lock_guard<std::mutex> lock(api_mu_);
    api_->SubscribeMarketData(ptrs.data(), static_cast<int>(ptrs.size()));
  }

  CThostFtdcMdApi* api_;
  Args args_;
  QuoteQueue* queue_;
  int req_id_ = 0;
  std::atomic<bool> ready_{false};
  std::atomic<bool> failed_{false};
  std::mutex sub_mu_;
  std::mutex api_mu_;
  std::unordered_set<std::string> seen_;
  std::vector<std::string> queued_;
};

void AppendLevel(std::ostream& out, const char* price_key, const char* vol_key,
                 double price, int vol) {
  out << ",\"" << price_key << "\":" << JsonNumber(price) << ",\"" << vol_key
      << "\":" << vol;
}

std::string ToJson(const QuotePod& pod) {
  std::ostringstream out;
  out << "{\"inst\":" << JsonString(pod.inst) << ",\"last\":" << JsonNumber(pod.last)
      << ",\"open\":" << JsonNumber(pod.open) << ",\"high\":" << JsonNumber(pod.high)
      << ",\"low\":" << JsonNumber(pod.low)
      << ",\"preSettle\":" << JsonNumber(pod.pre_settle)
      << ",\"preClose\":" << JsonNumber(pod.pre_close)
      << ",\"settle\":" << JsonNumber(pod.settle)
      << ",\"limitUp\":" << JsonNumber(pod.upper)
      << ",\"limitDown\":" << JsonNumber(pod.lower)
      << ",\"turnover\":" << JsonNumber(pod.turnover)
      << ",\"avg\":" << JsonNumber(pod.avg) << ",\"oi\":" << JsonNumber(pod.oi)
      << ",\"vol\":" << pod.volume;
  static const char* kBidPx[] = {"bid1", "bid2", "bid3", "bid4", "bid5"};
  static const char* kAskPx[] = {"ask1", "ask2", "ask3", "ask4", "ask5"};
  static const char* kBidVol[] = {"bidVol1", "bidVol2", "bidVol3", "bidVol4", "bidVol5"};
  static const char* kAskVol[] = {"askVol1", "askVol2", "askVol3", "askVol4", "askVol5"};
  for (int i = 0; i < 5; ++i) {
    AppendLevel(out, kBidPx[i], kBidVol[i], pod.bid[i], pod.bid_vol[i]);
    AppendLevel(out, kAskPx[i], kAskVol[i], pod.ask[i], pod.ask_vol[i]);
  }
  out << ",\"update_time\":" << JsonString(pod.update_time)
      << ",\"tradingDay\":" << JsonString(pod.trading_day) << ",\"ts\":\""
      << IsoNow() << "\",\"source\":\"ctp\"}";
  return out.str();
}

void WriterLoop(QuoteQueue* queue, std::stop_token /*st*/) {
  std::uint64_t seen_drops = 0;
  while (true) {
    QuotePod pod{};
    std::uint64_t drops = 0;
    if (!queue->Pop(&pod, &drops)) {
      break;
    }
    if (drops > seen_drops && (drops % 1024) < 8) {
      std::cerr << "[mystabx-md-feed] quote queue dropped " << drops << "\n";
      seen_drops = drops;
    }
    const std::string line = ToJson(pod);
    std::cout << line << '\n';
    std::cout.flush();
  }
}

void StdinLoop(MdFeedSpi* spi, std::stop_token st) {
  const int fd = STDIN_FILENO;
  const int flags = fcntl(fd, F_GETFL, 0);
  if (flags >= 0) {
    fcntl(fd, F_SETFL, flags | O_NONBLOCK);
  }
  std::string buf;
  while (!st.stop_requested()) {
    pollfd pfd{};
    pfd.fd = fd;
    pfd.events = POLLIN;
    const int pr = poll(&pfd, 1, 200);
    if (pr < 0) {
      if (errno == EINTR) {
        continue;
      }
      break;
    }
    if (pr == 0) {
      continue;
    }
    char tmp[512];
    const ssize_t n = ::read(fd, tmp, sizeof(tmp));
    if (n < 0) {
      if (errno == EAGAIN || errno == EWOULDBLOCK || errno == EINTR) {
        continue;
      }
      break;
    }
    if (n == 0) {
      break;
    }
    buf.append(tmp, static_cast<std::size_t>(n));
    std::size_t pos = 0;
    while ((pos = buf.find('\n')) != std::string::npos) {
      std::string line = buf.substr(0, pos);
      buf.erase(0, pos + 1);
      if (line.rfind("sub ", 0) == 0) {
        spi->RequestSub(line.substr(4));
      }
    }
  }
}

}  // namespace

int main(int argc, char** argv) {
  Args args;
  if (!ParseArgs(argc, argv, args)) {
    PrintUsage(argv[0]);
    return 2;
  }
  if (!args.flow.empty() && args.flow.back() != '/' && args.flow.back() != '\\') {
    args.flow.push_back('/');
  }

  CThostFtdcMdApi* api =
      CThostFtdcMdApi::CreateFtdcMdApi(args.flow.c_str(), false, false);
  if (!api) {
    std::cerr << "[mystabx-md-feed] CreateFtdcMdApi failed\n";
    return 1;
  }

  QuoteQueue queue;
  MdFeedSpi spi(api, args, &queue);
  api->RegisterSpi(&spi);
  api->RegisterFront(const_cast<char*>(args.front.c_str()));
  api->Init();

  std::cerr << "[mystabx-md-feed] running front=" << args.front
            << " broker=" << args.broker << "\n";

  std::jthread writer([&](std::stop_token st) { WriterLoop(&queue, st); });
  std::jthread stdin_thread([&](std::stop_token st) { StdinLoop(&spi, st); });

  while (!spi.Failed()) {
    std::this_thread::sleep_for(std::chrono::milliseconds(200));
  }

  stdin_thread.request_stop();
  stdin_thread.join();
  queue.Stop();
  writer.join();
  api->Release();
  return 1;
}

// mystabx-md-feed — CTP MdApi → JSONL stdout for server_api / Python MD bridge.
// Built only when MYSTABX_WITH_CTP=ON and SDK libs are present.
//
// One JSON object per line (no secrets):
//   {"inst":"c2705","last":2380,"bid1":2379,"ask1":2381,"vol":12345,"ts":"...","source":"ctp"}

#include "ThostFtdcMdApi.h"

#include <atomic>
#include <chrono>
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <iomanip>
#include <iostream>
#include <mutex>
#include <sstream>
#include <string>
#include <thread>
#include <vector>

namespace {

bool ValidPrice(double v) {
  if (!std::isfinite(v)) {
    return false;
  }
  // CTP uses DBL_MAX-ish sentinels for empty book levels.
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
  oss << std::setprecision(12) << v;
  return oss.str();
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

std::string TrimCtp(const char* s) {
  if (!s) {
    return {};
  }
  std::string out(s);
  while (!out.empty() && out.back() == ' ') {
    out.pop_back();
  }
  return out;
}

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
      << " --front tcp://host:port --broker 3070 --inst c2705[,c2701] "
         "[--flow DIR]\n"
         "Credentials: prefer env MYSTABX_CTP_USER / MYSTABX_CTP_PASSWORD "
         "(avoid --user/--password so secrets stay off argv/ps).\n";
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
      std::string cur;
      for (char c : raw) {
        if (c == ',' || c == ';') {
          if (!cur.empty()) {
            out.instruments.push_back(cur);
            cur.clear();
          }
        } else if (c != ' ') {
          cur.push_back(c);
        }
      }
      if (!cur.empty()) {
        out.instruments.push_back(cur);
      }
    } else if (a == "-h" || a == "--help") {
      PrintUsage(argv[0]);
      std::exit(0);
    } else {
      std::cerr << "unknown arg: " << a << "\n";
      return false;
    }
  }
  // Prefer env so credentials are not visible in `ps` argv.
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
  MdFeedSpi(CThostFtdcMdApi* api, Args args)
      : api_(api), args_(std::move(args)) {}

  void OnFrontConnected() override {
    std::cerr << "[mystabx-md-feed] front connected, login...\n";
    CThostFtdcReqUserLoginField req{};
    std::snprintf(req.BrokerID, sizeof(req.BrokerID), "%s",
                  args_.broker.c_str());
    std::snprintf(req.UserID, sizeof(req.UserID), "%s", args_.user.c_str());
    std::snprintf(req.Password, sizeof(req.Password), "%s",
                  args_.password.c_str());
    api_->ReqUserLogin(&req, ++req_id_);
  }

  void OnFrontDisconnected(int reason) override {
    ready_.store(false);
    std::cerr << "[mystabx-md-feed] front disconnected reason=" << reason
              << "\n";
  }

  void OnRspUserLogin(CThostFtdcRspUserLoginField* /*login*/,
                      CThostFtdcRspInfoField* info, int /*requestId*/,
                      bool /*isLast*/) override {
    if (info && info->ErrorID != 0) {
      std::cerr << "[mystabx-md-feed] login failed id=" << info->ErrorID
                << " msg=" << TrimCtp(info->ErrorMsg) << "\n";
      failed_.store(true);
      return;
    }
    ready_.store(true);
    std::cerr << "[mystabx-md-feed] login ok, subscribe...\n";
    SubscribeAll();
  }

  void OnRspSubMarketData(CThostFtdcSpecificInstrumentField* inst,
                          CThostFtdcRspInfoField* info, int /*requestId*/,
                          bool /*isLast*/) override {
    if (info && info->ErrorID != 0) {
      std::cerr << "[mystabx-md-feed] subscribe failed id=" << info->ErrorID
                << "\n";
      return;
    }
    if (inst) {
      std::cerr << "[mystabx-md-feed] subscribed " << TrimCtp(inst->InstrumentID)
                << "\n";
    }
  }

  void OnRtnDepthMarketData(CThostFtdcDepthMarketDataField* data) override {
    if (!data) {
      return;
    }
    const std::string inst = TrimCtp(data->InstrumentID);
    const std::string update = TrimCtp(data->UpdateTime);
    std::ostringstream line;
    line << '{' << "\"inst\":\"" << inst << '"' << ',' << "\"last\":"
         << JsonNumber(data->LastPrice) << ',' << "\"bid1\":"
         << JsonNumber(data->BidPrice1) << ',' << "\"ask1\":"
         << JsonNumber(data->AskPrice1) << ',' << "\"bidVol1\":"
         << data->BidVolume1 << ',' << "\"askVol1\":" << data->AskVolume1
         << ',' << "\"bid2\":" << JsonNumber(data->BidPrice2) << ','
         << "\"ask2\":" << JsonNumber(data->AskPrice2) << ',' << "\"bidVol2\":"
         << data->BidVolume2 << ',' << "\"askVol2\":" << data->AskVolume2
         << ',' << "\"bid3\":" << JsonNumber(data->BidPrice3) << ','
         << "\"ask3\":" << JsonNumber(data->AskPrice3) << ',' << "\"bidVol3\":"
         << data->BidVolume3 << ',' << "\"askVol3\":" << data->AskVolume3
         << ',' << "\"bid4\":" << JsonNumber(data->BidPrice4) << ','
         << "\"ask4\":" << JsonNumber(data->AskPrice4) << ',' << "\"bidVol4\":"
         << data->BidVolume4 << ',' << "\"askVol4\":" << data->AskVolume4
         << ',' << "\"bid5\":" << JsonNumber(data->BidPrice5) << ','
         << "\"ask5\":" << JsonNumber(data->AskPrice5) << ',' << "\"bidVol5\":"
         << data->BidVolume5 << ',' << "\"askVol5\":" << data->AskVolume5
         << ',' << "\"vol\":" << data->Volume << ',' << "\"oi\":"
         << data->OpenInterest << ',' << "\"ts\":\"" << IsoNow() << '"' << ','
         << "\"update_time\":\"" << update << '"' << ','
         << "\"source\":\"ctp\"" << '}';
    std::lock_guard<std::mutex> lock(out_mu_);
    std::cout << line.str() << '\n';
    std::cout.flush();
  }

  void OnRspError(CThostFtdcRspInfoField* info, int /*requestId*/,
                  bool /*isLast*/) override {
    if (info) {
      std::cerr << "[mystabx-md-feed] rsp error id=" << info->ErrorID
                << " msg=" << TrimCtp(info->ErrorMsg) << "\n";
    }
  }

  bool Failed() const { return failed_.load(); }

 private:
  void SubscribeAll() {
    if (args_.instruments.empty()) {
      return;
    }
    pending_ = args_.instruments;
    std::vector<char*> ptrs;
    ptrs.reserve(pending_.size());
    for (auto& s : pending_) {
      ptrs.push_back(s.data());
    }
    api_->SubscribeMarketData(ptrs.data(), static_cast<int>(ptrs.size()));
  }

  CThostFtdcMdApi* api_;
  Args args_;
  int req_id_ = 0;
  std::atomic<bool> ready_{false};
  std::atomic<bool> failed_{false};
  std::vector<std::string> pending_;
  std::mutex out_mu_;
};

}  // namespace

int main(int argc, char** argv) {
  Args args;
  if (!ParseArgs(argc, argv, args)) {
    PrintUsage(argv[0]);
    return 2;
  }

  // Ensure trailing slash for CTP flow path.
  if (!args.flow.empty() && args.flow.back() != '/' && args.flow.back() != '\\') {
    args.flow.push_back('/');
  }

  CThostFtdcMdApi* api =
      CThostFtdcMdApi::CreateFtdcMdApi(args.flow.c_str(), false, false);
  if (!api) {
    std::cerr << "[mystabx-md-feed] CreateFtdcMdApi failed\n";
    return 1;
  }

  MdFeedSpi spi(api, args);
  api->RegisterSpi(&spi);
  api->RegisterFront(const_cast<char*>(args.front.c_str()));
  api->Init();

  std::cerr << "[mystabx-md-feed] running front=" << args.front
            << " broker=" << args.broker << "\n";

  // Block until process is killed by parent (Python bridge).
  while (!spi.Failed()) {
    std::this_thread::sleep_for(std::chrono::seconds(1));
  }

  api->Release();
  return 1;
}

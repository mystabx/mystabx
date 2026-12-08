# CTP 行情 SSE

| 项 | 值 |
| --- | --- |
| 版本 | v0.6.5 |
| 日期 | 2026-12-08（Asia/Shanghai） |
| 状态 | 本机可跑：Python API 桥接 SSE + 模拟 tick；有 frameworks + `hongyuan.local.toml` + `mystabx-md-feed` 时接真实 MdApi |

配套规划：项目计划「CTP 行情 SSE」；宏源凭证见 [ctp-hongyuan.md](ctp-hongyuan.md)。

## 1. 目标

浏览器通过 **SSE（`text/event-stream`）** 持续接收行情 tick，首页「CTP 行情推送」卡片默认订阅**国内玉米主力**合约。

## 2. 端点

| 方法 | 路径 | 说明 |
| --- | --- | --- |
| GET | `/api/md/sse?inst=c2705` | SSE 主流（多合约逗号分隔） |
| GET | `/md/sse?inst=…` | 别名 |
| GET | `/api/md` | 合同摘要与默认玉米主力 |
| GET | `/api/health` | 含 `md.mode` / `md.corn_main` |

开发期经 Vite 代理：浏览器打开 `http://127.0.0.1:5173/`，EventSource 连同源 `/api/md/sse?…` → `127.0.0.1:8080`。

## 3. SSE 约定

- `Content-Type: text/event-stream`
- 首包：`event: hello`，`data` 含 `mode`（`mock` \| `ctp`）、`inst`、`corn_main`、`note`
- 业务：`event: tick`，`data` 一行 JSON：

```json
{"inst":"c2705","last":2380.0,"bid1":2379.0,"ask1":2381.0,"vol":12345,"ts":"2026-12-08T10:00:00.000+08:00","source":"mock","seq":1}
```

| 字段 | 说明 |
| --- | --- |
| `inst` | 合约代码 |
| `last` / `bid1` / `ask1` | 最新 / 买一 / 卖一；无效价可为 `null` |
| `vol` | 成交量 |
| `ts` | ISO-8601 时间戳 |
| `source` | `mock` 或 `ctp` |
| `seq` | 进程内递增序号（可选 `id:`） |

- 心跳：约每 15s `event: ping`
- 断线：浏览器 `EventSource` 自动重连；首版不做 `Last-Event-ID` 补发

## 4. 玉米主力（可改）

默认写死在 `deploy/config/md.toml.example`：

```toml
[md]
corn_main = "c2705"   # 国内玉米主力 cYYMM；换月后改此值
default_inst = "c2705"
```

覆盖方式（勿提交密钥）：

1. 复制为 `deploy/config/md.local.toml` 改 `corn_main`
2. 或 `export MYSTABX_CORN_MAIN=c2701`

主力规则：以宏源/交易所当前持仓量等规则解析；本仓库首版用配置写死，注明可改。

## 5. Mock vs CTP

| 条件 | 行为 |
| --- | --- |
| 缺 `third_party/ctp/.../thostmduserapi_se` **或** 缺 `deploy/config/hongyuan.local.toml` | **模拟 tick**，`source=mock`，页上标注「模拟」 |
| frameworks + `hongyuan.local.toml` + 已构建 `mystabx-md-feed` + 非空账号口令 | 拉起 C++ Md 桥，`source=ctp` |
| 资产齐全但二进制/凭证不全 | 降级 mock，并在 `hello.note` / health 中说明原因 |

构建 Md 桥：

```bash
cmake -S . -B build -DMYSTABX_WITH_CTP=ON
cmake --build build --target mystabx-md-feed
```

凭证：`cp deploy/config/hongyuan.toml.example deploy/config/hongyuan.local.toml` 后填写，或导出 `MYSTABX_CTP_USER` / `PASSWORD`（及 AppID/AuthCode，行情登录通常需 user/password）。**禁止**提交 `*.local.toml`。

桥接数据流：

```
CTP MdApi OnRtnDepthMarketData
  → mystabx-md-feed（JSONL stdout）
  → api/md/ctp_feed.py
  → TickBus fan-out
  → GET /api/md/sse
  → Vue EventSource 首页卡片
```

## 6. 启动

```bash
./start.sh check
./start.sh          # api(8080) → ui(5173)；SSE 随 Python 桥自动启用
```

URL：

- UI：`http://127.0.0.1:5173/`
- SSE：`http://127.0.0.1:8080/api/md/sse?inst=c2705`
- health：`http://127.0.0.1:8080/api/health`

## 7. 非目标（本阶段）

交易下单、全市场无过滤推送、历史 K 线、完整多租户鉴权、生产级连接数配额。

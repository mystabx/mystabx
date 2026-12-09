---
access: lite
---

# CTP 行情 WebSocket

| 项 | 值 |
| --- | --- |
| 版本 | v0.6.13 |
| 日期 | 2026-12-08（Asia/Shanghai） |
| 状态 | 本机可跑：C++ `server_api`（Drogon）优先；否则 Python 桥。有 frameworks + `hongyuan.local.toml` + `mystabx-md-feed` 时 `source=ctp` / `md.mode=ctp`；**顶栏徽章与 `/api/health.env` 读 `hongyuan` 的 `env_mode` / `trading_env`（宏源仿真 ⇒ `sim` /「仿真」，勿因 `source=ctp` 标成实盘）**；否则 mock（徽章「仿真」、`env=sim`） |

配套：宏源凭证见 [ctp-hongyuan.md](../brokers/ctp-hongyuan.md)。旧 SSE 路径仍可由 Python 桥提供，首页已切到 WebSocket。

## 1. 目标

浏览器通过 **WebSocket** 持续接收行情 tick。v0.6.9 起首页主视觉为 quant.land 风格库页；玉米主力报价以顶栏**次要芯片**展示（合约 / 最新价 / 模拟·实盘），不打断主布局。

## 2. 端点

| 类型 | 路径 | 说明 |
| --- | --- | --- |
| WS | `/ws/md?inst=c2705` | 行情主流（多合约逗号分隔） |
| WS | `/ws?inst=…` | 别名 |
| GET | `/api/md` | 合同摘要与默认玉米主力 |
| GET | `/api/health` | 含 `md.mode` / `md.corn_main` |
| GET | `/api/md/sse?inst=` | 遗留 SSE（Python 桥可选） |

开发期经 Vite 代理：浏览器打开 `http://127.0.0.1:5173/`，`WebSocket` 连同源 `/ws/md?…` → `127.0.0.1:8080`。

## 3. WebSocket 约定

统一信封：

```json
{"type":"tick","env":"sim","seq":1,"data":{"inst":"c2705","last":2197.0,"bid1":2196.0,"ask1":2198.0,"vol":12345,"ts":"…","source":"ctp"}}
```

| type | 说明 |
| --- | --- |
| `hello` | 首包：`mode`（`mock` \| `ctp`）、`inst`、`corn_main`、`note` |
| `tick` | 行情；`data` 字段同下表 |
| `ping` / `pong` | 服务端约 15s ping（Python）；客户端可发 `{"type":"ping"}` |

| 字段 | 说明 |
| --- | --- |
| `inst` | 合约代码 |
| `last` / `bid1`–`bid5` / `ask1`–`ask5` | 最新与五档价；无效价为 `null` |
| `bidVol1`–`bidVol5` / `askVol1`–`askVol5` | 五档挂量 |
| `open` / `high` / `low` / `preSettle` / `preClose` / `settle` | 开高低、昨结、昨收、今结；没有则为 `null` |
| `limitUp` / `limitDown` / `oi` / `avg` / `turnover` | 涨跌停、持仓、均价、成交额 |
| `vol` | 成交量（0 是合法值） |
| `update_time` / `tradingDay` | CTP 更新时刻与交易日 |
| `ts` | ISO-8601 UTC |
| `source` | `mock` 或 `ctp`。`source=ctp` 只表示这路进程接的是 CTP，不等于当前一定有新成交 |
| `seq` | 进程内递增序号 |

合约代码大小写不敏感匹配（郑商所 / 中金所前缀按 CTP 习惯大写，其余小写）。同一页里的订阅合并成一条 `/ws/md`。

断线：前端约 1.5s 重连；首版不做序号补发。午盘休市时可能只有最后一笔快照，没有新 tick。

`mystabx-md-feed` 在回调里只把行情拷进有界队列（满则丢最旧），写线程再打 JSONL。标准输入一行 `sub c2705,rb2705` 可追加订阅。API 在增删自选时写入该行。子进程退出后 API 会退避重拉，已成功连上 CTP 之后不会自动改回 mock。改字段或订阅协议后需重启 `./start.sh` 才会作用到正在跑的 8080。

## 4. 进程边界（无 Thost 进 server_api）

```
CTP MdApi OnRtnDepthMarketData
  → mystabx-md-feed（gateway；链接 Thost；JSONL stdout）
  → process pipe / 子进程 stdout
  → server_api MdBridge（无 CTP 头文件）
  → TickBus fan-out
  → WS /ws/md
  → Vue 顶栏次要报价芯片（主页 quant.land 风格布局）
```

`server_api` **禁止**链接 `thostmduserapi_se` / 包含 `ThostFtdc*.h`。凭证经环境变量传给 `mystabx-md-feed`（不放 argv）。

## 5. 玉米主力（可改）

默认写死在 `deploy/config/md.toml.example`：

```toml
[md]
corn_main = "c2705"
default_inst = "c2705"
```

覆盖：`deploy/config/md.local.toml` 或 `MYSTABX_CORN_MAIN`。**禁止**提交 `*.local.toml` / 密钥。

## 6. Mock vs CTP

| 条件 | 行为 |
| --- | --- |
| 缺 frameworks **或** 缺 `hongyuan.local.toml` | mock，`source=mock` |
| frameworks + local.toml + `mystabx-md-feed` + 非空账号口令 | CTP 子进程，`source=ctp` |
| 资产不全 | 降级 mock，`hello.note` / health 说明原因 |

写入或更新 `hongyuan.local.toml` 后必须**重启 API**。`./start.sh check` 打印 frameworks / local.toml / md-feed 就绪摘要（不含凭证）。

```bash
cmake -S . -B build -DMYSTABX_WITH_CTP=ON
cmake --build build --target mystabx-md-feed server_api
```

`server_api` 需要本机 Drogon（`brew install drogon`）。缺 Drogon 时 `start.sh` 回退 Python 桥（同样提供 `/ws/md`）。

## 7. 启动

```bash
./start.sh check
./start.sh
```

- UI：`http://127.0.0.1:5173/`
- WS：`ws://127.0.0.1:8080/ws/md?inst=c2705`
- health：`http://127.0.0.1:8080/api/health`

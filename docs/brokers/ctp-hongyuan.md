---
access: lite
---

# 宏源 CTP 对接说明

| 项 | 值 |
| --- | --- |
| 版本 | v0.6.6 |
| 日期 | 2026-12-08（Asia/Shanghai） |
| 状态 | 对接信息与配置占位；行情经 `mystabx-md-feed` → `server_api` WS（见 [ctp-md-ws.md](../marketdata/ctp-md-ws.md)） |
| 渠道 | **宏源期货 CTP**（本阶段优先仿真；不含 SimNow） |

配套：SDK 布局见 [../../third_party/ctp/README.md](../../third_party/ctp/README.md)；可入库模板见 [../../deploy/config/hongyuan.toml.example](../../deploy/config/hongyuan.toml.example)。

## 1. 仿真 vs 实盘

| | 仿真（`env_mode = "sim"`） | 实盘（`env_mode = "live"`） |
| --- | --- | --- |
| 用途 | 联调、回归、流程验证 | 真实资金交易 |
| 前置 | 宏源仿真电信前置（见下表） | 以期货公司最新通知为准，**勿**与仿真混用 |
| 配置 | `deploy/config/hongyuan.toml` / `*.local.toml` | 独立 profile / 独立本地文件 |
| 凭证 | 仿真账号 + AppID + AuthCode | 实盘账号 + 对应授权；永不入库 |
| 界面 | 常驻「仿真」徽章（`env_mode=sim`；即使 `source=ctp` 也是仿真） | 常驻「实盘」徽章；报单需显式确认 |

仿真与实盘使用不同前置、密钥、会话对象与配置命名空间（见架构 §7）。

## 2. 公开连接字段（可入库）

以下为宏源**仿真**侧常用公开字段（以期货公司最新通知为准；变更时只改本地配置，不必改代码）：

| 键 | 示例 / 说明 |
| --- | --- |
| `broker_id` | `3070` |
| `md_front` | `tcp://101.230.79.235:32213`（行情 · 电信） |
| `td_front` | `tcp://101.230.79.235:32205`（交易 · 电信） |
| `env_code` | `hongyuan` |
| `env_mode` | `sim`（仿真）或 `live`（实盘） |
| `remark` | 如「宏源期货仿真 · 电信前置」 |

备用 / 其他线路以前置通知为准；本仓库不固化多条线路表。

## 3. 凭证字段（占位，勿提交真实值）

| 键 | 环境变量（优先） | 说明 |
| --- | --- | --- |
| `user_id` | `MYSTABX_CTP_USER` | 柜台资金账号 |
| `password` | `MYSTABX_CTP_PASSWORD` | 柜台口令 |
| `app_id` | `MYSTABX_CTP_APP_ID` | 看穿式 / 终端认证 AppID |
| `auth_code` | `MYSTABX_CTP_AUTH_CODE` | 授权码 |

模板中一律写 `${MYSTABX_CTP_*}` 或空字符串。本机覆盖：

```bash
cp deploy/config/hongyuan.toml.example deploy/config/hongyuan.local.toml
# 编辑 local 文件，或 export 上述环境变量
```

`deploy/config/*.local.toml` 已 gitignore，**禁止**提交。

## 4. 与 SDK / 构建的关系

- 头文件与合规 PDF：`third_party/ctp/`（可入库）
- macOS frameworks（`macos-universal/lib/`）/ Linux `.so`（`linux-x86_64/lib/`）：本地放置，gitignore
- 构建：`cmake -DMYSTABX_WITH_CTP=ON` 时 `gateway` 发现 SDK，并可生成 `mystabx-md-feed`；默认 `OFF` 仍可编 mock
- 行情 WS：浏览器 `/ws/md`（经 `server_api`，无 Thost）；玉米主力默认见 `deploy/config/md.toml.example`（可改）

## 5. 安全约定

1. 不把真实账号、口令、授权码写入 example、文档正文或 git。  
2. 不提交 `.env`、`*.local.toml`、含凭证的日志。  
3. 实盘 profile 与仿真 profile 分文件；UI / API 消息携带 `env` 标识。

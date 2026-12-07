# mystabx C++ 工具 CLI / 配置约定（CLI11）

| 项 | 内容 |
|---|---|
| 文档版本 | v0.2.1 |
| 日期 | 2026-12-07（Asia/Shanghai） |
| 状态 | 设计规划；落地以 [架构设计](./architecture.md) 为准 |
| 配套文档 | [架构](./architecture.md) · [产品设计](./product-design.md) · [仓库说明](../README.md) |
| 外部参考 | CLI11 用法灵感：[微信文章](https://mp.weixin.qq.com/s/v2TFhr-TQqKNG8nefVBOZw)（**非**产品对标） |

> 抽取**可复用到 mystabx C++ 二进制**的配置 / CLI 能力。  
> mystabx 身份：原生 macOS 客户端（规划：Swift + SwiftUI / AppKit）+ C++ 核心（引擎 / Runtime / Gateway）。CLI 是运维与联调面，不是第二套交易权威，也不是 Web/Python API。

---

## 1. 为何纳入

`mystabx-gateway`、`mystabx-runtime`、回测 / catalog CLI、以及未来的聚合运维入口，需要统一：

| 诉求 | mystabx 约定 |
|---|---|
| 多来源配置 | CLI11：`CLI > env > 默认值`；可选 TOML/INI |
| 运维子命令 | `add_subcommand` + callback |
| 帮助 / 版本 | 自动 `-h/--help`、`-v/--version` |
| 脚本可观测 | `CLI::ParseError` → 稳定退出码 |
| 密钥暴露 | 柜台口令**禁止**推荐 argv；走环境变量或本地密钥文件 |

---

## 2. 适用范围

| 二进制 | 说明 |
|---|---|
| `mystabx-gateway` | CTP 连接参数、日志、IPC 名 |
| `mystabx-runtime` | mode、`allow_live`、Monitor bind、风控配置路径 |
| backtest / catalog CLI（规划） | 快照 id、输出目录 |
| 聚合 `mystabx` CLI（远期） | `doctor`、`query_*`；不替代 Runtime 单写者 |

原生 App（Swift 偏好界面）可写同一配置面，但**权威校验**仍在 C++。

---

## 3. 约定摘要

1. 统一 `--config` 指向 `deploy/config/*.toml`（或文档化的路径）。  
2. 环境变量前缀 `MYSTABX_`。  
3. `mode` 默认 `sim`；`allow_live` 默认 false。  
4. `--help` / `--version` 必须可用。  
5. 口令：`MYSTABX_CTP_PASSWORD` 等；不进进程列表友好路径。

---

## 4. 变更记录

| 版本 | 日期 | 说明 |
|---|---|---|
| v0.2.1 | 2026-12-07 | 客户端表述对齐 Swift 优先 |
| v0.2.0 | 2026-12-07 | 去掉 Python/Vue 语境；对齐根目录 C++ |
| v0.1.x | 2026-12-07 | 初版 |

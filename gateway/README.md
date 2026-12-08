# gateway

CTP Md/Td API 封装：登录、订阅、报撤单、重连与回调入队。

- 目录名：`gateway/`（不加 `ctp-` 前缀）
- 模块/目标名约定：`mystabx-gateway`（不加 `ctp-` 前缀）
- 理想状态：仓库内唯一直接依赖 CTP 头文件的模块（`server_api` **不**链接 Thost）
- CTP SDK：仓库根 `third_party/ctp/`（见该目录 README）

## 构建

```bash
# 默认：不链 CTP，无二进制也可配置成功
cmake -S . -B build -DMYSTABX_WITH_CTP=OFF
# 真实 Md 桥（供 server_api / Python 管道消费）：
cmake -S . -B build -DMYSTABX_WITH_CTP=ON
cmake --build build --target mystabx-md-feed
```

`MYSTABX_WITH_CTP=ON` 时：

1. 必须有 `third_party/ctp/include/ThostFtdc*.h`
2. Apple：若存在 `macos-universal/lib/*.framework` 则链接并提示；缺失则 **WARNING**（头文件仍可用）。目录名因官方包为 `x86_64`+`arm64` fat 二进制，不用 `macos-arm64`。
3. Linux：若存在 `linux-x86_64/lib/*.so` 则链接；缺失则 WARNING
4. 库齐全时额外生成可执行文件 **`mystabx-md-feed`**：`OnRtnDepthMarketData` → JSONL stdout，供 `server_api` MdBridge / `api/md/ctp_feed.py` 接入 `/ws/md`

## 宏源对接

公开前置与凭证键名见 [docs/brokers/ctp-hongyuan.md](../docs/brokers/ctp-hongyuan.md)；  
配置模板：`deploy/config/hongyuan.toml.example`（复制为 `*.local.toml`，勿提交真实口令）。  
行情 WebSocket 与玉米主力默认值见 [docs/marketdata/ctp-md-ws.md](../docs/marketdata/ctp-md-ws.md)、`deploy/config/md.toml.example`。

INTERFACE 库 `mystabx-gateway` 仍为领域封装占位；`mystabx-md-feed` 是当前可运行的 Md→JSONL 桥。

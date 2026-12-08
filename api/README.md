# api

HTTP / WebSocket 服务层。

目标形态（architecture v0.6.x）：C++（默认 Drogon）可执行进程 **`server_api`**（历史名 `mystabx-server`），提供 REST + WebSocket，保持薄、无业务规则，**不依赖 CTP 头文件 / 不链接 Thost**。行情经 `mystabx-md-feed` 子进程 JSONL 管道接入。

## C++ `server_api`

依赖：本机 [Drogon](https://drogon.org)（macOS：`brew install drogon`）。

```bash
cmake -S . -B build -DMYSTABX_WITH_CTP=ON
cmake --build build --target server_api
./build/api/server_api --host 127.0.0.1 --port 8080
```

| 类型 | 路径 | 说明 |
| --- | --- | --- |
| GET | `/api/health` | 存活、版本、`md` 行情源状态 |
| GET | `/api/docs` | 知识平台目录计数（`docs/<slug>/`） |
| GET | `/api/docs/{slug}` | 某侧栏目录的 markdown 列表 |
| GET | `/api/docs/{slug}/{name}` | 读取一篇 markdown 正文 |
| GET | `/api/md` | WS 合同摘要与默认玉米主力 |
| WS | `/ws/md?inst=` | 行情推送（信封 `type/env/seq/data`） |
| WS | `/ws?inst=` | 别名 |

布局：`include/`、`src/`（`main`、`docs_api`、`md_bus`、`md_config`、`md_bridge`、`md_ws`）。门户约定见 [../docs/README.md](../docs/README.md)。

## Python 开发桥接（回退）

无 `server_api` 二进制时，`./start.sh` 使用 **stdlib Python**：

```bash
python3 api/dev_server.py --host 127.0.0.1 --port 8080
```

同样提供 `/ws/md`（及可选遗留 `/api/md/sse`）。`md/`：TickBus、mock、CTP 子进程桥。

`./start.sh` 优先 `build/**/server_api`；否则 `api/dev_server.py`。

行情合同：[../docs/marketdata/ctp-md-ws.md](../docs/marketdata/ctp-md-ws.md)。

# api

HTTP / WebSocket 服务层。

目标形态（architecture v0.6.x）：C++（默认 Drogon）可执行进程 `mystabx-server`，提供 REST + WebSocket，保持薄、无业务规则，不依赖 CTP 头文件。

## 当前本机可用桥接

在 C++ `mystabx-server` 落地前，仓库提供 **stdlib Python** 薄服务：

```bash
python3 api/dev_server.py --host 127.0.0.1 --port 8080
```

| 路径 | 说明 |
| --- | --- |
| `GET /api/health` | 存活检查（`ok` / `version` / `env`） |
| `GET /` | 指向 health 的简短索引 |

`./start.sh` 优先启动已构建的 `build/**/mystabx-server`；若无二进制则自动回退到 `api/dev_server.py`。

布局：`include/`、`src/`（C++ 实现用）、`dev_server.py`（开发桥接）。

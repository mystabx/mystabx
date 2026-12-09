---
access: lite
---

# CTP 行情 SSE（遗留）

> **v0.6.6 起首页与主路径改为 WebSocket。** 请阅读 [ctp-md-ws.md](ctp-md-ws.md)。

Python 开发桥仍可选提供 `GET /api/md/sse`（`event: tick`），合同字段与 tick JSON 与 WS `data` 一致。新集成请使用 `/ws/md`。

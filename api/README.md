# api

C++ HTTP / WebSocket 服务层（默认 Drogon，可替换）。

职责：REST 查询与命令、WS 推送、JSON 序列化、静态文件托管。保持薄，无业务规则；不依赖 CTP 头文件。

布局：`include/`、`src/`。可执行进程规划名为 `mystabx-server`。

# REST / WebSocket 合同摘要

| 类型 | 路径 | 说明 |
| --- | --- | --- |
| GET | `/api/health` | 存活、版本、行情源 |
| GET | `/api/docs` | 知识目录计数 |
| GET | `/api/docs/{slug}` | 目录 md 列表 |
| GET | `/api/docs/{slug}/{name}` | md 正文 |
| GET | `/api/md` | 行情合同摘要 |
| GET | `/api/md/history` | 历史 K 线 / tick（Parquet 优先；见 [history-data-read](../guides/history-data-read.md)） |
| WS | `/ws/md?inst=` | 行情推送 |

详情：[../marketdata/ctp-md-ws.md](../marketdata/ctp-md-ws.md)、[../architecture.md](../architecture.md)、[../guides/history-data-read.md](../guides/history-data-read.md)。

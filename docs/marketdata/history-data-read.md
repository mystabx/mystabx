---
access: pro
---

# 历史行情读取（摘要）

权威方案与实现细节见搭建指南：

→ **[历史行情读取方案](../guides/history-data-read.md)**

| 项 | 值 |
| --- | --- |
| 版本 | v0.6.61 |
| 数据 | `data/history/` Hive Parquet + `history_db` / `ticks` 回退 |
| 接口 | `GET /api/md/history`（契约不变） |
| 优先序 | 分区裁剪 Parquet → SQLite/CSV → 空 bars（不造假） |

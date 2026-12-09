---
access: pro
---

# 历史行情读取方案（Data 层）

| 项 | 值 |
| --- | --- |
| 版本 | v0.6.61 |
| 日期 | 2026-12-09（Asia/Shanghai） |
| 状态 | 已落地分区裁剪 Parquet 读取基础；SQLite/CSV 回退仍可用 |
| 合同 | `GET /api/md/history`（前端契约稳定） |
| 实现 | `api/md/parquet_history.py` + `api/md/history.py`；Vite 经 `md.history_cli` |

配套：Hive 目录说明见 [`data/history/README.md`](../../data/history/README.md)；图表对接见 [lightweight-charts.md](lightweight-charts.md)；架构 Data 节见 [architecture.md](../architecture.md)。

## 1. 目标

在架构 **Data** 层（原 SQLite + 文件 + CTP）增加**历史行情只读**能力，覆盖本机已迁移的 ~500GB Hive Parquet（`tick` / `minute1` 等），并与现有 `/api/md/history` 对齐，不改前端调用约定。

## 2. 磁盘布局

```
data/
  history/                 # Hive Parquet（不入库 git）
    daily/symbol=<SYM>/year=<Y>/…
    minute1/
      symbol=<SYM>/…                           # near-live / 近端合约
      kind=listed/exchange=<EX>/symbol=<SYM>/…
      kind=continuous/exchange=<EX>/symbol=<小写品种>主力连续/…
    minute5/…              # 目前极稀疏，聚合请用 minute1
    tick/                  # 同上 kind + near-live；日分区 day=<D>
  history_db/              # SQLite 热点/近端辅助（simnow.db / hongyuan.db）
  ticks/                   # CSV tick 近端落盘
  meta/                    # contracts / main_contract / calendar …
```

**连续 vs 挂牌**

| 类型 | 目录 | 符号示例 |
| --- | --- | --- |
| 挂牌合约 | `kind=listed/.../symbol=RB2701` 或 near-live `symbol=RB2701` | `RB2701` |
| 主力连续 | `kind=continuous/.../symbol=rb主力连续` | `rb主力连续`（查询可带 `kind=continuous`） |

## 3. 读取优先序（权威）

```
请求 /api/md/history
  │
  ├─1─ Hive Parquet（按 symbol/year/month[/day] 分区裁剪）
  │     source = "history_parquet"
  │
  ├─2─ 若无分区 / 无 pyarrow / 读空 → SQLite history_db（K 线）
  │     或 data/ticks CSV（tick）
  │     source = "history_db" | "ticks_csv"
  │
  └─3─ 仍空 → ok:true, bars:[], source:"none"
        （不造假数据；前端显示缺口 / 重试）
```

**可选后续（未实现）**：把热点 Parquet 窗口写入 SQLite 作进程内/落盘缓存；缓存键 `symbol+period+from+to+kind`。

## 4. API

```http
GET /api/md/history?symbol=RB2701&period=1m&from=2020-01-01&to=2026-12-09&limit=20000
GET /api/md/history?symbol=rb主力连续&period=1m&kind=continuous&from=2024-01-01&to=2024-01-31
```

| 参数 | 说明 |
| --- | --- |
| `symbol` / `inst` | 合约；连续可用 `rb主力连续` |
| `period` | `tick` / `1m` / `5m` / `15m` / `30m` / `1h` / `1d` |
| `from` / `to` | `YYYY-MM-DD`；缺省时分钟线取近端若干月，tick 取最近一日 |
| `limit` | 默认 20000，最大 50000 |
| `kind` | 可选 `auto`（默认）/ `listed` / `continuous` |
| `exchange` | 可选；缩小 listed/continuous 扫描（如 `SHFE`） |

响应字段与既有合同一致：`ok` / `symbol` / `period` / `source` / `bars[{ts,o,h,l,c,v}]` / `next`。  
`ts` 为**真实 UTC 秒**；日线用交易日历日的 UTC 零点。tick 可含 `avg`（累计 VWAP）。

**空与失败语义**

| 情况 | 行为 |
| --- | --- |
| 缺 `symbol` | `ok:false`, `error:missing_symbol`, `bars:[]` |
| 非法 `period` | `ok:false`, `error:bad_period` |
| 无数据 | `ok:true`, `bars:[]`, `source:"none"`（可带 `fallback_from`） |
| 缺 pyarrow | 跳过 Parquet，走 SQLite/CSV；安装见下 |

## 5. 分区裁剪与限额

- 只打开与 `from`/`to` 相交的 `year=` / `month=`（tick 再裁 `day=`）目录下的 `*.parquet`。  
- 单次请求软上限：分钟线约 **120** 个 part 文件；tick 约 **14** 个（约两周）。  
- **禁止**对 `data/history/tick` 做全树 `rglob`。  
- `5m`/`15m`/`30m`/`1h` 由 **1m** 聚合（`minute5` 数据集过稀）。  
- tick 的 `volume` 为累计值，接口返回**差分**；同秒多笔合并为一点（满足图表严格升序）。
- 未传 `from`/`to` 时，分时只读**最新一个**分区（`day=` 或无日分区时的最新 `month=` 文件），并按 `trading_day` 留最后一个交易日。时间列认 `datetime`，没有则认 `ts`。

依赖（可选但推荐）：

```bash
python3 -m pip install --user 'pyarrow>=14'
```

无 pyarrow 时仍可回退 SQLite/CSV；多年历史不可用。

## 6. 接入点

| 路径 | 角色 |
| --- | --- |
| Vite 开发 | `ui/vite-md-history-middleware.ts` → 能 `import pyarrow` 的 Python（`MYSTABX_PYTHON` 优先）跑 `md.history_cli` |
| Python 桥 | `api/dev_server.py` → `md.history.history_payload` |
| C++ `server_api` | `GET /api/md/history` 与 `/md/history`：工作线程 `posix_spawn` 同一 `md.history_cli`（不链接 Arrow / Thost）。改动后需重启 `./start.sh` |

冒烟：

```bash
cd api && PYTHONPATH=. python3 -m md.history_cli symbol=RB2701 period=1m from=2026-11-01 limit=10
```

## 7. 已实现 vs 延期

**已实现**

- Data 层方案文档与架构说明更新  
- Hive 分区感知 Parquet 读取（minute1 / daily / tick；连续 / 挂牌）  
- `/api/md/history` 优先 Parquet，回退 SQLite/CSV；FE 路径不变  
- Vite 与 Python 桥共用 `history_payload`

**延期**

- SQLite 热点写穿缓存、无限历史 `next` 游标分页  
- 主连换月 marker、缺口 whitespace、郑商所三位代码特殊映射表全覆盖  
- 全量 tick 年跨度一次拉齐（必须按日分页）

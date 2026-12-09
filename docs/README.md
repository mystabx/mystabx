# docs 归集约定

知识平台（门户）侧栏每一项对应本目录下一子目录（英文 slug）。目录内只放该主题的 markdown；侧栏计数 = 该目录 `.md` 文件数。搭建经验默认写进对应子目录，不要散落在 `docs/` 根下。

## 侧栏映射

| 分组 | 显示名 | 子目录 |
| --- | --- | --- |
| 浏览 | 柜台接入 | `brokers/` |
| 浏览 | 行情 | `marketdata/` |
| 浏览 | 交易 | `trading/` |
| 浏览 | 风控 | `risk/` |
| 浏览 | 回测 | `backtest/` |
| 浏览 | 搭建指南 | `guides/` |
| 浏览 | 代码示例 | `examples/` |
| 浏览 | 命令 | `commands/` |
| 浏览 | 配置 | `config/` |
| 浏览 | 接口约定 | `api/` |
| 浏览 | 专题 | `topics/` |
| 学习 | 系统学习 | `learn/`（默认文：`operations-manual.md` 操作手册） |
| 学习 | 搭建手册 | `playbook/`（默认文：`architecture.md` 架构文档；≠ 操作手册） |

## 根目录保留

| 文件 / 目录 | 用途 |
| --- | --- |
| `product-design.md` / `architecture.md` | 产品与架构权威稿（门户「专题 / 系统学习」可链到摘要页） |
| `changelog.md` / `versioning.md` | 版本规范与 z 明细 |
| `assets/` | 共享图示 |

## 门户读写

- `GET /api/docs` — 各 slug 文件计数  
- `GET /api/docs/{slug}` — 该目录 md 列表  
- `GET /api/docs/{slug}/{name}` — 正文（markdown）  
- 前端：`#/{slug}` 分类页（标题+计数、摘要、搜索/排序、卡片网格），`#/{slug}/{name}` 渲染  
- 「系统学习」侧栏点击默认打开 `#/learn/operations-manual`；分类页仍为 `#/learn`。用户可见功能变更须同步操作手册，见 [guides/ops-manual-sync.md](guides/ops-manual-sync.md) 与根目录 `AGENTS.md`。  
- 「搭建手册」侧栏点击默认打开 `#/playbook/architecture`；分类页仍为 `#/playbook`。  


量化平台演示（后台）使用同一套壳层，侧栏为 **固定菜单**（见 [product-design.md](product-design.md) §12），**不**映射本目录子文件夹，与本约定无关。

---
access: ultra
---

# 后端开发规范与高性能组件规划

| 项 | 值 |
| --- | --- |
| 版本 | v0.6.60 |
| 日期 | 2026-12-09（Asia/Shanghai） |
| 状态 | 规划稿：行情链路已落地，交易/风控/回测待建设 |
| 范围 | C++20 后端、Python 离线工具、API/WS 契约、数据与测试 |
| 关联 | [架构设计](../architecture.md)、[API 说明](../../api/README.md)、[gateway](../../gateway/README.md)、[前端组件规范](frontend-components.md) |

本文是 mystabx 后端开发的统一规范。新增模块必须遵守；存量代码按模块逐步迁移，不做与任务无关的大规模重命名。

## 1. 目标与边界

- 生产交易链路使用 C++：行情、报单、风控、会话、回测、配置全部在 C++ 内完成。
- Python 只用于离线研究、数据清洗、迁移脚本和内部工具，不进入生产报单链路。
- 浏览器只负责呈现与交互；风控和交易判断不得依赖前端。
- 默认单操作者、仅绑定回环地址；仿真与实盘使用独立配置、会话和前置。
- 可靠性优先于吞吐：委托、成交、风控结果不允许静默丢失；行情允许合帧/丢弃中间值，但必须可观测。
- 所有优化必须有基准或 Profiling 数据支撑。

## 2. 仓库现状

| 状态 | 内容 |
| --- | --- |
| 已落地 | C++20、Drogon `server_api`、`mystabx-md-feed`（CTP Md → JSONL）、Python 回退桥、Vue 前端 |
| 已定义 | `gateway`、`marketdata`、`risk`、`runtime`、`engine`、`catalog`、`schemas` 目录边界 |
| 骨架阶段 | `marketdata`、`risk`、`runtime`、`engine`、`catalog`、`schemas` |
| 工程基线缺失 | 暂无 `.clang-format`、`.clang-tidy`、CMake Presets、CI、正式测试 |
| 已知差距 | TickBus 同步 fan-out、md-feed 回调内写 stdout、子进程退出不自动重启、重连无按 `seq` 补发 |

差距详情见 [架构设计 §4.1](../architecture.md) 的“实现与设计的差距”。

## 3. 模块边界与依赖规则

| 模块 | 职责 | 允许依赖 | 禁止 |
| --- | --- | --- | --- |
| `schemas/` | POD、REST/WS 消息、错误码 | 仅标准库 | 框架、业务逻辑、IO |
| `gateway/` | CTP Md/Td 封装、登录、订阅、报撤单 | CTP SDK、`schemas` | HTTP/WS、业务规则 |
| `marketdata/` | Tick/深度归一化、合约映射、分发 | `schemas`、队列 | UI、数据库、CTP 头文件 |
| `risk/` | 限价带、手数、资金、时段、重复单 | `schemas`、`catalog` | 网络、阻塞 IO、柜台调用 |
| `runtime/` | 会话、订单状态机、仿真/实盘编排 | `gateway`、`risk`、`marketdata`、`catalog` | 直接依赖 Drogon |
| `engine/` | 回测撮合、绩效、批量计算 | `schemas`、`catalog`、Arrow/Parquet | 网络、UI、CTP |
| `catalog/` | 合约、交易所、前置配置 | `schemas`、SQLite | 行情推送、报单 |
| `api/` | 路由、JSON、WS 推送、静态文件 | `runtime`、`catalog`、`marketdata` | CTP/Thost、业务规则、阻塞等待 |

强制规则：

- `server_api` 不链接 Thost，不包含 CTP 头文件。
- `gateway/` 是唯一直接依赖 CTP SDK 的模块；`mystabx-md-feed` 是唯一直接跑 Md 回调的进程。
- 浏览器与后端是两个进程，只通过 REST/WebSocket 通信。
- `schemas/` 是前后端、模块之间的唯一契约来源；禁止各模块自定义同名结构。
- 仿真/实盘的所有响应与推送必须携带 `env`。

## 4. C++ 开发规范

### 4.1 语言与命名

- 标准：C++20，`CMAKE_CXX_EXTENSIONS OFF`，不使用编译器扩展。
- 类型/结构体/枚举：PascalCase；行情交易数据结构统一 `Data` 后缀，如 `TickData`、`OrderData`、`PositionData`。
- 函数/方法：新增代码统一 PascalCase；存量小写方法不强制批量重命名。
- 变量/参数：`snake_case`；成员变量 `snake_case_`；常量 `kPascalCase`。
- 文件：`snake_case.hpp/.cpp`；命名空间 `mystabx::<module>`。
- 头文件使用 `#pragma once`；禁止在头文件中 `using namespace`。
- 宏只用于构建开关和平台差异，统一大写；业务逻辑禁止用宏。
- 格式：新增 `.clang-format`（2 空格、100 列、Google 风格基线）；新增 `.clang-tidy`。
- 编译告警：`-Wall -Wextra -Wpedantic -Wshadow -Wconversion`；新目标逐步启用 `-Werror`。

### 4.2 错误与异常

- C++20 没有 `std::expected`；使用项目内 `Result<T>` 或 `tl::expected`，不要为错误处理强行升 C++23。
- 可预期失败（参数错误、风控拒绝、柜台拒单）返回 `ErrorCode` 与原因，不抛异常。
- 异常只允许出现在启动、配置加载、不可恢复初始化阶段。
- CTP 回调、行情热路径、报单热路径禁止抛异常。
- 错误码集中在 `schemas/`，按模块分段；禁止用字符串当错误码。
- 可能失败的函数加 `[[nodiscard]]`。

```cpp
enum class ErrorCode : std::uint16_t {
  kOk = 0,
  kInvalidArgument = 1001,
  kRiskRejected = 2001,
  kGatewayRejected = 3001,
};

template <class T>
using Result = tl::expected<T, Error>;
```

### 4.3 线程与实时路径

- CTP 回调只做一件事：把 POD 消息拷贝进有界队列，立即返回。
- 禁止在 CTP 回调里做 JSON 序列化、写 stdout、写磁盘、发网络、长时间持锁。
- Drogon IO 线程禁止阻塞；回测、风控、数据库操作交给工作线程。
- 每个交易会话保持单写者模型；状态机只在一个线程内推进，跨线程用消息传递。
- 行情允许合并/丢弃中间值；委托、成交、风控拒绝不得丢弃。
- 队列必须有界；队列满时策略明确：行情丢最旧并计数，交易回报拒绝新请求或阻塞，不允许无界增长。
- 生命周期优先使用 `std::jthread` + `stop_token`；禁止裸 `detach`。

### 4.4 价格、数量与时间

- 新增撮合、风控、账务统一使用定点整数：
  - `Price`：以最小变动价位为单位的 `int64_t`。
  - `Qty`：手数 `int64_t`。
  - `Money`：最小货币单位 `int64_t`，币种和精度显式定义。
- `double` 只允许出现在行情接入边界和 JSON 展示层。
- 禁止用 `double` 做资金、保证金、盈亏的累加和相等判断。
- 价格精度、合约乘数、最小变动价位来自 `catalog`，禁止硬编码。
- 时间统一 UTC 纳秒；延迟测量用 `steady_clock`，业务时间用 `system_clock`，交易所时间单独字段保存。
- 交易日、夜盘归属、换月由后端计算，前端和策略不自行推断。

### 4.5 配置、日志与密钥

- 配置用 TOML；`deploy/config/*.example` 入库，`*.local.toml` 不入库。
- 启动时一次性校验配置，失败快速退出；运行期不读取未定义的配置项。
- 凭证优先环境变量或本地配置文件；文件权限 `0600`。
- 日志、异常、审计中必须脱敏；禁止打印完整账号、口令、密钥。
- 日志使用异步、结构化日志；建议先用 `spdlog`，热路径要求更高时评估 `Quill`。
- 热路径禁止 `std::endl`、大对象序列化、每 Tick 打日志。
- 日志队列有界；队列满时丢弃低级别日志并计数，不能反压交易线程。

### 4.6 API 与 WebSocket

- Controller 保持薄：参数校验 → 调 `runtime`/`catalog` → 返回结果；不写业务规则。
- 统一响应：成功 `data`，失败 `{ code, message, details, request_id }`。
- 报单必须支持 `client_order_id` 幂等键；后端去重并返回首次结果。
- 查询接口支持分页、时间范围、合约过滤；禁止无上限全量返回。
- WS 统一信封：`{ type, env, seq, ts, data }`；重连后先拉快照，再接增量。
- 每个 WS 连接独立有界发送队列；行情可合帧/丢弃中间值，委托/成交/状态不可丢。
- 破坏性变更升 `/api/v2`；新增字段保持向后兼容。
- 默认只绑定 `127.0.0.1`；开发期 CORS 使用显式白名单，禁止 `*`。

### 4.7 风控与交易状态

- 风控在发往 CTP 之前同步执行；风控内部错误按“拒绝”处理（fail closed）。
- 拒单原因码稳定、可枚举、可展示；柜台拒绝与风控拒绝分开。
- 订单状态机集中定义，覆盖：待报、已报、部分成交、全部成交、已撤、废单、未知。
- 启动、重连、日终必须做持仓/委托/成交对账；未知状态不得静默忽略。
- 实盘环境需要显式门闩；前端确认只是体验，后端必须再次校验。
- 撤单、全部撤单、平仓等批量操作必须可审计。

### 4.8 数据与存储

- SQLite 只存配置、审计、回测任务摘要；开启 WAL、`busy_timeout`，保持单写者。
- Tick/Bar 历史用 Parquet，按 `kind/instrument/year/month/day` 分区，Zstd 压缩。
- 大文件先写临时文件再 `rename`；带 schema 版本和校验和。
- 研究侧用 DuckDB/Polars 直接查 Parquet；不要把 Tick 全量灌进 SQLite。
- 数据质量检查：重复、乱序、缺口、异常价格、交易时段外数据；问题必须可追溯。

## 5. Python 开发规范

- 定位：研究、数据清洗、回测分析、迁移脚本；不进入生产报单链路。
- Python 3.11+；使用 `uv` 管理依赖，`ruff` 格式化/lint，`mypy` 或 `pyright` 类型检查，`pytest` 测试。
- 大数据优先 Polars + PyArrow + DuckDB；pandas 仅用于兼容既有脚本。
- 热点用 Numba/Cython；与 C++ 交互用 pybind11/nanobind，并释放 GIL。
- 热循环内不创建 Python 对象，不逐行调用 Python 回调。
- 脚本放 `tools/`，提供 CLI、类型标注和测试；Notebook 不作为生产交付物。
- Python 与 C++ 通过 Parquet/Arrow schema 共享数据，不通过 pickle 或临时 CSV。

如果未来要把 Python 策略纳入运行时，必须单独做架构决策，明确 GIL、异常、内存、线程和部署边界，不能直接嵌入报单路径。

## 6. 性能预算

以下为初始目标，落地后用 Google Benchmark / perf / Instruments 校准。

| 路径 | 目标 | 说明 |
| --- | --- | --- |
| CTP 回调入队 | p99 < 20µs，零分配 | 只拷贝 POD，不序列化、不写 IO |
| 行情归一化 + 发布 | p99 < 50µs | 单合约单线程基准 |
| WS 单客户端 fan-out | p99 < 1ms | 不含网络，队列有界 |
| 盘前风控 | p99 < 500µs | 纯内存、无 IO |
| 报单内部路径 | p99 < 2ms | 不含 CTP 网络往返 |
| Drogon 事件循环阻塞 | 单次 < 1ms | 禁止同步等待 |
| 回测吞吐 | 按合约记录基准 | 流式读取，不整段加载 |
| 24 小时内存 | 无持续增长 | 队列/缓冲全部有上限 |
| 消息丢弃 | 行情可丢并计数；委托/成交零丢弃 | 指标必须可观测 |

设计顺序固定为：**估算消息速率与峰值 → 选择队列/线程模型 → 定义缓冲上限与背压 → 加指标 → 压测验收**。

## 7. 高性能组件库选型

### 7.1 C++

| 能力 | 选型 | 状态 | 说明 |
| --- | --- | --- | --- |
| HTTP/WS | **Drogon** | 采用 | 现有 `server_api`；不同时引入第二套 HTTP 框架 |
| JSON | **jsoncpp** | 采用 | API 现有；高频解析可增加 simdjson |
| 配置 | **toml++** | 采用 | 轻量、头文件友好 |
| 日志 | **spdlog** | 采用 | 延迟敏感时评估 Quill |
| 无锁队列 | **moodycamel::ConcurrentQueue** | 采用 | MPMC；SPSC 可用 rigtorp/SPSCQueue |
| 单元测试 | **GoogleTest** | 采用 | 每个模块独立测试目标 |
| 基准测试 | **Google Benchmark** | 采用 | 热路径至少一个基准 |
| 静态分析 | **clang-tidy**、cppcheck | 采用 | CI 强制 |
| Profiling | **perf**、Tracy、heaptrack | 按需 | macOS 用 Instruments 补充 |
| 列式数据 | **Apache Arrow + Parquet** | 采用 | 历史 Tick/Bar |
| 分析查询 | **DuckDB** | 采用 | 研究/回测读取 Parquet |
| 本地库 | **SQLite** | 采用 | 配置、审计、任务摘要 |
| 并行计算 | oneTBB / Taskflow | 评估 | 批量回测、参数扫描 |
| 数学/定价 | Eigen、QuantLib | 评估 | 不放进报单热路径 |
| 指标/监控 | Prometheus C++、OpenTelemetry | 后续 | 先做指标，再考虑 tracing |
| 二进制协议 | FlatBuffers / Cap'n Proto | 暂不 | v1 用 JSON，高频通道再换 |
| 消息中间件 | ZeroMQ / NATS / Kafka | 暂不 | 单机 v1 不需要 |
| 超低延迟网络 | Aeron、DPDK、AF_XDP | 暂不 | 明确需要再做 |

备选但不建议混用：Boost.Asio/Beast、uWebSockets 可以替代 Drogon，但同一能力只保留一个主库。

### 7.2 Python（研究/工具）

| 能力 | 选型 | 说明 |
| --- | --- | --- |
| 环境/依赖 | uv、ruff、mypy/pyright、pytest | 统一工具链 |
| 数据处理 | Polars、PyArrow、DuckDB、NumPy、pandas | Polars 优先，pandas 兼容 |
| 性能加速 | Numba、Cython、pybind11/nanobind | 热点与 C++ 交互 |
| 指标/统计 | TA-Lib、statsmodels、scikit-learn | 研究按需 |
| 机器学习 | LightGBM/XGBoost、PyTorch、Optuna | 研究按需 |
| 回测/研究 | vectorbt、NautilusTrader、vn.py | 用于验证，不直接替代 C++ engine |
| 数据质量 | Pandera、Great Expectations | 入库前校验 |
| Profiling | py-spy、scalene、memray | 性能排查 |
| 内部工具 API | FastAPI + Pydantic v2 | 仅工具，不替代 Drogon |

### 7.3 依赖纪律

- 每个能力只保留一个主库；禁止同类库并存。
- 新增依赖必须说明：许可证、维护活跃度、构建/包体影响、性能收益、负责人、替代方案。
- AGPL-3.0 项目引入新库前必须做许可证兼容性检查。
- 不为一个小功能引入整套框架；优先标准库和已有依赖。

## 8. 测试、CI 与可观测性

### 8.1 测试

- 单元测试：每个模块独立 GoogleTest 目标，不依赖网络和真实 CTP。
- 集成测试：mock gateway + JSONL 回放，覆盖登录、订阅、报单、撤单、重连。
- 故障注入：重复消息、乱序、缺口、断连、慢客户端、队列满、管道断开。
- 回测确定性：固定时钟、固定随机种子、golden 结果对比。
- 契约测试：REST/WS 字段、错误码、`seq`、`env`、精度。
- Sanitizer：Debug/CI 启用 ASan + UBSan；并发测试启用 TSan。
- Fuzz：JSONL、配置、API 参数解析。
- 基准：Google Benchmark，记录基线；性能回退按缺陷处理。

### 8.2 CI

- 构建矩阵：macOS + Linux；clang 为主，gcc 兼容。
- CMake Presets + Ninja + ccache/sccache。
- 流水线：格式检查 → clang-tidy → 编译 → 单测 → Sanitizer → 基准（非阻塞或定时）。
- 单元测试禁止访问网络和真实柜台。
- 构建产物与版本号、changelog 保持一致。

### 8.3 指标与健康检查

至少暴露：

- `md_ticks_total`、`md_queue_depth`、`md_drops_total`
- `ws_clients`、`ws_send_queue_depth`、`ws_dropped_total`
- `order_submit_latency`、`risk_reject_total`、`gateway_reject_total`
- `reconnect_total`、`md_feed_restarts_total`、`last_tick_age_ms`

`/api/health` 返回版本、环境、行情源、队列深度、最后 Tick 时间、子进程状态。审计日志只追加、不可篡改。

### 8.4 安全

- 默认绑定 `127.0.0.1`；局域网开放必须显式配置并加 HTTPS/WSS。
- 密钥只放环境变量或本地配置文件；文件权限 `0600`。
- 日志、异常、审计脱敏；禁止提交真实凭证。
- 依赖定期做许可证与漏洞检查。
- CTP SDK 与第三方库遵循厂商许可证；仓库整体 AGPL-3.0。

## 9. 当前优先修复项

1. **TickBus 背压**：[md_bus.cpp](../../api/src/md_bus.cpp) 目前同步 fan-out，慢订阅者会阻塞发布者。改为每订阅者有界队列 + 丢弃/合帧 + 队列深度指标。
2. **md-feed 回调阻塞**：[md_feed_main.cpp](../../gateway/src/md_feed_main.cpp) 在 CTP 回调里序列化并写 stdout，管道满会反压回调线程。改为回调只入队，独立线程序列化/写管道，处理 `EPIPE`。
3. **子进程守护**：`mystabx-md-feed` 退出后 `server_api` 目前只记日志。增加重启退避、健康状态、降级 mock 和告警。
4. **重连与序号**：固定等待重连，无按 `seq` 补发。改为指数退避 + 快照 + 序号缺口重同步。
5. **工程基线**：补齐 `.clang-format`、`.clang-tidy`、CMake Presets、CI、GoogleTest 和基础 benchmark。

## 10. 实施顺序

| 阶段 | 内容 | 验收 |
| --- | --- | --- |
| P0 | `schemas` 契约/错误码/`Result<T>`；日志、配置、有界队列；修复 TickBus 背压；md-feed 写线程与子进程守护；格式/静态分析/测试/CI | 行情链路无阻塞、队列有界、指标可见；CI 通过 |
| P1 | `gateway` Td 仿真登录/报撤单；`runtime` 订单状态机；`risk` 盘前检查；REST 报单/撤单 + WS 回报；幂等与对账 | 仿真环境完成报单、撤单、回报、持仓刷新 |
| P2 | `catalog` + SQLite 配置/审计；合约元数据；历史数据管道与数据质量 | 配置可持久化，历史数据可校验 |
| P3 | `engine` 回测撮合、绩效、进度推送；确定性回放与基准 | 回测结果可复现，性能有基线 |
| P4 | 二进制 WS、Arrow/Parquet 深度集成、独立回测进程、Prometheus/OpenTelemetry、可选时序库 | 高频通道与可观测性达标 |

与 [架构设计 §10](../architecture.md) 的实现顺序一致，但把可靠性、背压和测试基线提前到 P0。

## 11. Definition of Done

- [ ] 模块边界、依赖方向、线程模型已说明。
- [ ] 错误码、`Result<T>`、拒绝原因已定义。
- [ ] 单元测试 + 集成/回放测试通过。
- [ ] 热路径无异常、无阻塞 IO、无每消息分配。
- [ ] 队列有界，满队列策略明确，指标可见。
- [ ] 配置启动校验，密钥脱敏，日志限流。
- [ ] REST/WS 契约与 `schemas` 一致，兼容性明确。
- [ ] 风控失败按拒绝处理，订单状态机覆盖未知状态。
- [ ] Sanitizer 与 clang-tidy 通过。
- [ ] 热路径有基准数据，性能回退可发现。
- [ ] 用户可见行为变更同步更新操作手册与 changelog。

## 12. 参考

- [架构设计](../architecture.md)
- [API 说明](../../api/README.md)
- [gateway 说明](../../gateway/README.md)
- [行情 WS 合同](../marketdata/ctp-md-ws.md)
- [前端组件规范](frontend-components.md)
- [CMake 构建](../../CMakeLists.txt)
- [TickBus 实现](../../api/src/md_bus.cpp)
- [md-feed 实现](../../gateway/src/md_feed_main.cpp)

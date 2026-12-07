# mystabx

面向国内期货场景的开源量化交易客户端：**原生 macOS 界面（Swift + AppKit）+ C++ 计算与 CTP 核心**。

- **本机单操作者应用**（暂无多用户 / 角色 / ACL）
- **高性能因子 / 回测 / 策略运行时**（C++，仓库根目录模块）
- **CTP 仿真与柜台接入**（`gateway/`，与计算引擎模块分离）
- **数据存储**（历史 Parquet + 权威 SQLite + 热行情 SHM；见架构文档）

仓库：https://github.com/mystabx/mystabx.git  
许可证：MIT No Attribution（见 [LICENSE](./LICENSE)）  
文档版本：**v0.4.3**（2026-12-07，Asia/Shanghai）  
本机工作目录约定：`/Users/x/Documents/mystabx`。

## 架构总览

三层边界：原生客户端（根目录 AppKit 壳）→ C++ 核心（引擎 + Gateway）→ 数据（SQLite / Parquet / SHM）。

![mystabx 分层架构总览](./docs/assets/architecture-overview.svg)

矢量图源文件：[docs/assets/architecture-overview.svg](./docs/assets/architecture-overview.svg)。细节与铁律见 [架构设计](./docs/architecture.md)。

## 文档

完整设计以简体中文维护：

| 文档 | 说明 | 读者 |
|---|---|---|
| [产品设计](./docs/product-design.md) | 定位、单操作者场景、原生客户端、分期路线图 | 产品 / 技术负责人 |
| [架构设计](./docs/architecture.md) | 铁律、C++ 目录、CTP、数据存储、IPC、原生 UI 接入、CLI | 架构师 / 核心开发 |
| [macOS 客户端](./docs/macos-client.md) | AppKit 工程目录、Xcode 打开/构建、Swift↔C++ 桥 | Mac 客户端开发 |
| [CTP 异步风险备忘](./docs/ctp-async-risks.md) | 原生 CTP 多线程回调风险与平台吸收方式 | 交易链路开发 |
| [C++ CLI/配置（CLI11）](./docs/cli-config.md) | 工具 env 绑定、子命令、help/version、退出码 | 平台 / Gateway / 运维 |
| [数据库设计](./docs/database-design.md) | `platform.db` 表结构（rev5，无 RBAC） | 后端 / 数据 |
| [审计 / 风险日志](./docs/audit-logging.md) | 订单与风控操作审计（非用户权限系统） | 架构 / 风控 |
| [实现差距](./docs/implementation-gap.md) | 相对设计稿的代码现状 | 开发 |

### 阅读顺序

1. 先读 **产品设计**：确认「做什么 / 不做什么」、原生客户端规划、分期。  
2. 再读 **架构设计**：模块边界、数据与 CTP；C++ 参数面读 [cli-config.md](./docs/cli-config.md)。  
3. 落库时读 **数据库设计**；订单/风控留痕读 **审计 / 风险日志**。

## 语言、目录与数据边界（摘要）

| 层级 | 目录 | 技术 | 职责 |
|---|---|---|---|
| 原生客户端 | 根目录 `Mystabx.xcodeproj` · `Mystabx/` · `MystabxBridge/` · `CppCore/` | **Swift + AppKit**（UIKit 仅预留） | 窗口壳已可编译；经 ObjC++ 薄桥同进程调用 C++ |
| 计算与执行 | `engine/` `backtest/` `runtime/` `catalog/` `ipc/` | C++20 | 因子、回测、策略、Guardian、Monitor |
| 柜台接入 | `gateway/` | C++ | CTP（宏源仿真起步）；回调零工作量 |
| 数据落盘 | `data/` | Parquet + SQLite + 审计 JSONL | 见架构文档 |
| 品牌 | `brand/` | 图标 / 字标源文件 | 原生客户端与打包引用 |

热行情：Gateway → **共享内存 FlatBuffers** → Runtime；下单/控制：**UDS + FlatBuffers**（进程拆分时）。  
同进程原生客户端可直接链接 Runtime/Engine 库，仍须遵守单写者与风控铁律。

**已移除（v0.4.0）：** Python `studio/`、Vue `ui/`、nanobind、多用户登录 / 角色 / 菜单 ACL。

## 状态

P0→壳：C++ 模块与 AppKit 工程均在仓库根目录（CMake C++20 + `Mystabx.xcodeproj`）；桥接冒烟可编译。业务盯盘/下单 UI 仍按分期推进；`data/` 仅保留布局说明。

## 构建（C++）

```bash
cmake -S . -B build -DCMAKE_BUILD_TYPE=RelWithDebInfo
cmake --build build --target mystabx-runtime mystabx-gateway -j
./start.sh   # 冒烟启动 gateway + runtime 骨架
```

可选：`-DMYSTABX_WITH_CTP=ON`（需本地放入 `gateway/third_party/ctp/lib/*.framework`）。

## 构建（macOS App）

```bash
open Mystabx.xcodeproj
# 或：
xcodebuild -scheme Mystabx -configuration Debug -derivedDataPath DerivedData build
```

细节见 [docs/macos-client.md](./docs/macos-client.md)。

## 参与贡献

1. Fork 本仓库  
2. 新建特性分支  
3. 提交代码与文档  
4. 发起 Pull Request  

贡献前请先阅读 [架构设计中的铁律与语言边界](./docs/architecture.md)。

## 文档变更记录（摘要）

| 版本 | 日期 | 说明 |
|---|---|---|
| v0.4.1 | 2026-12-07 | 客户端规则：优先 Swift（SwiftUI / AppKit）；C/C++/Objective-C 仅局部底层 |
| v0.4.0 | 2026-12-07 | 架构转向：原生 macOS + C++ 根目录；移除 Python/Vue；取消用户/权限体系；schema rev5 |
| v0.3.x | 2026-12-07 | 此前：Python studio + Vue ui + platform/ 下 C++；机构 RBAC 设计 |
| v0.1.0 | 2026-12-07 | 首版产品与架构落库 |

# mystabx 实现差距（对照设计稿）

| 项 | 内容 |
|---|---|
| 日期 | 2026-12-07（Asia/Shanghai） |
| 对照文档 | 产品 / 架构 **v0.4.3** · macOS 客户端 v0.1.1 · 数据库 **v0.5.0（schema rev5）** · 审计 v0.2.1 · CTP 异步 v0.2.1 · CLI11 v0.2.1 |
| 对照代码 | `/Users/x/Documents/mystabx` |

仓库处于 **Phase 0.5**：C++ 模块与 AppKit 工程均在仓库根目录；可编译并经桥调用 `catalog`；业务 UI 未做。

---

## 1. 已落地、且与新设计方向一致

| 项 | 现状 |
|---|---|
| 目录边界 | 根目录 `engine/` `backtest/` `runtime/` `catalog/` `ipc/` `gateway/`；无 `platform/` 包一层；无 `studio/` / `ui/` |
| CMake | 根 `CMakeLists.txt`；已去掉 `MYSTABX_BUILD_BINDINGS` / nanobind |
| CTP 隔离 | `MYSTABX_WITH_CTP` 默认关；SDK 在 `gateway/third_party/ctp` |
| 默认仿真 | Runtime 骨架 `mode=sim`、`allow_live=false` |
| 缺快照拒绝 | `backtest` 在 `data_snapshot_id` 为空时不接受任务（无回放） |
| 风控最小检查 | `Guardian::check` 拒绝非正手数和超过 `max_order_volume` |
| IPC 帧头 | `FrameCodec` 长度前缀；非完整 FlatBuffers/SHM |
| Schema | `platform_v1.sqlite.sql` **rev5**：无用户/RBAC/租户表 |
| 启动脚本 | `start.sh` 仅构建并冒烟 gateway + runtime |
| macOS AppKit 壳 | 根目录 `Mystabx.xcodeproj`；Swift → ObjC++ → C ABI → `catalog` 冒烟可编译 |

---

## 2. 只有骨架 / 未做

| 模块 | 现状 |
|---|---|
| 原生业务 UI | 仅窗口壳；无盯盘 / 下单 / 策略工作流 |
| C++ 全量接入 App | 暂只链 `catalog`；`engine` / `runtime` / `gateway` 未进 Xcode target |
| 因子 / 回测 / catalog | 计划 dict、空列表；无 Parquet、无 PIT |
| Gateway / Runtime | mock heartbeat 后退出；Monitor 未监听 `:8787` |
| CLI11 | 未接入；`main` 不读 argv / toml |
| 审计异步写 | 无 `audit.emit`；仅有表结构 |
| FlatBuffers | `schemas/ipc.skeleton.fbs` 仅 Heartbeat |
| 示例 | 旧 Python examples 已删；C++ examples 待补 |

---

## 3. 已明确删除、勿再当缺口补回

| 项 | 说明 |
|---|---|
| FastAPI / `studio.*` | 用户要求移除 |
| Vue 前端与 RBAC 管理页 | 用户要求移除 |
| 登录 JWT、Argon2 用户表、数据权限拦截 | 产品取消；文档已删 `auth-security.md` / `data-permission-intercept.md` |
| nanobind `studio._engine` | 绑定目录已删 |

---

## 4. 优先缺口（新基线）

1. C++ 入口改用 CLI11，并读 `deploy/config/*.toml`；live 双闸。  
2. 有界回调队列 + Runtime 单写者线程（mock 上先做）。  
3. Monitor 本机 API 真监听。  
4. 审计只追加路径（`risk.*` 不可被丢掉）。  
5. 一条真实算子 + Parquet 快照读取。  
6. AppKit 盯盘 / 下单最小闭环；Xcode 侧按需接入 `runtime` / `engine`。

---

## 5. 变更记录

| 日期 | 说明 |
|---|---|
| 2026-12-07 | 对照升至 v0.4.3：Xcode 工程上移仓库根 |
| 2026-12-07 | 对照升至 v0.4.2：AppKit 壳与桥接已落地 |
| 2026-12-07 | 对照升至 v0.4.1：客户端改为 Swift 优先（SwiftUI / AppKit） |
| 2026-12-07 | 按 v0.4.0 架构重写差距表；剔除 Python/Vue/RBAC 待办 |

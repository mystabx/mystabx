# mystabx 通用审计 / 风险日志架构

| 项 | 内容 |
|---|---|
| 文档版本 | v0.2.1 |
| 日期 | 2026-12-07（Asia/Shanghai） |
| 状态 | 设计稿；「必须 / 禁止」为可验收约束 |
| 配套文档 | [产品设计](./product-design.md) · [架构设计](./architecture.md) · [数据库设计](./database-design.md) · [CTP 异步风险备忘](./ctp-async-risks.md) |
| Schema | `audit_index`（`platform.db` rev5）+ 权威正文 `data/audit/*.jsonl` |

> 规定**操作与风险审计**的非阻塞写路径。  
> **不是**用户权限、登录或 ACL 审计子系统。  
> Gateway **回调线程禁止**同步刷盘或同步写库（与 R2 一致）。

---

## 1. 目标与边界

### 1.1 目标

1. **通用审计工具**：覆盖设置、策略、实验、catalog、系统运维，以及**交易 / 风控**事件。  
2. **交易过程风险优先**：Guardian 拒绝、熔断、流控、断线保护、越限意图等必须可检索、可按订单关联。  
3. **高性能**：热路径只做「构造轻量事件 + 入队」；落盘与索引在独立写线程。  
4. **可配置类别**：类别、最低严重级别、采样与开关由配置驱动；改配置可审计。

### 1.2 非目标

| 非目标 | 说明 |
|---|---|
| 用户登录 / RBAC 审计 | 产品已取消用户体系 |
| 用审计表替代订单权威流水 | 权威仍是 Runtime 内存 + `orders`/`order_fills` |
| Gateway 内业务审计编排 | Gateway 仅极少进程级点；用户态审计在 Runtime |
| 明文落柜台口令 | payload 只存哈希或脱敏摘要 |

---

## 2. 事件模型（摘要）

必填：`event_id`、`event_time`、`category`、`action`、`trace_id`（可生成）。  
交易类尽量带 `client_order_id`。  
`actor`：本地操作者标签或进程名（如 `runtime`、`operator-local`）。

类别枚举（与 DDL 一致）：`order` · `risk` · `settings` · `strategy` · `catalog` · `experiment` · `system`。

---

## 3. 写路径

```text
emit(event) → 有界队列 → 写线程追加 JSONL → 可选写 audit_index
```

- 队列满：`risk.*` / 关键 `order.*` **不可**静默丢（可阻塞非回调线程或落应急文件）；其它类别可配置降采样。  
- 回调线程禁止进入该写路径的同步段。

---

## 4. 与原生客户端

原生客户端（Swift / SwiftUI / AppKit）触发的设置 / 下单意图，审计在 **C++ 核心**落点产生，不在 UI 层「自己记一份」当权威。

---

## 5. 变更记录

| 版本 | 日期 | 说明 |
|---|---|---|
| v0.2.1 | 2026-12-07 | 客户端表述对齐 Swift 优先，不把 AppKit/ObjC++ 当作 UI 主语言 |
| v0.2.0 | 2026-12-07 | 去掉租户/认证审计语境；对齐单操作者与 rev5 |
| v0.1.0 | 2026-12-07 | 初版（含 auth 类别与租户） |

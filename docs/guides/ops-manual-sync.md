---
access: lite
---

# 操作手册同步约定

## 权威正文

- 用户操作手册：[`docs/learn/operations-manual.md`](../learn/operations-manual.md)  
- 门户落地：侧栏「系统学习」（`learn`）默认打开上述文档（`defaultDoc: operations-manual`）  
- **不是**「搭建手册」（`playbook`）：搭建 / 架构 Ebook 默认 `architecture`（`defaultDoc: architecture`），与操作手册分轨，勿互相覆盖默认落地

Agent / 贡献者规则入口：[AGENTS.md](../../AGENTS.md)。

## 何时必须更新

同一任务内，只要改动了**用户可见**的后台或门户行为，就更新操作手册（可小改一节，勿攒到事后）：

- 新增 / 改名 / 下线侧栏或路由（如自选、行情、交易台）  
- 改变操作路径（添加自选、主连页签、深链 `?inst=`、去交易台等）  
- 把 stub 换成真页，或真页能力增减（图表、下单、连接态）  
- 登录 / 演示入口 / 环境徽章等影响「怎么进、怎么看」的流程  

纯内部重构、仅测试、仅样式且不改操作语义 → 可不改手册；拿不准则改一句说明。

## 怎么改

1. 编辑 `docs/learn/operations-manual.md` 对应章节（现状表、步骤、易混对照）。  
2. 若新增学习类 md，仍放在 `docs/learn/`；**不要**改 `learn` 的 `defaultDoc`，除非产品明确更换默认落地。  
3. 前端静态目录：`ui/src/data/docs-catalog.generated.ts` 需与 `docs/<slug>/*.md` 同步（开发期 Vite middleware 读磁盘；构建 / 无 API 时用 generated）。改文档后可跑 `python3 tools/gen_docs_catalog.py`。  
4. 文档开放范围：在 md 顶部 YAML frontmatter 写 `access: all|lite|pro|ultra`（卡片标题上方徽章）；缺省 `all`。FE 回退映射见 `ui/src/data/docs-catalog-meta.ts` 的 `DOC_ACCESS`。  
5. 同任务 commit 一并带上手册（及必要的 generated / 摘要）改动。

## 验收自检

- [ ] 打开 `#/learn` 或点「系统学习」落到操作手册，而非空目录或其他默认文  
- [ ] 手册描述与当前 UI / 路由一致  
- [ ] 「搭建手册」默认仍为架构文档（`#/playbook/architecture` / `defaultDoc: architecture`），未与操作手册对调 

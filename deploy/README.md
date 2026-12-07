# deploy

Local / pilot deployment notes. Phase 1 default topology:

- `mystabx-ctp-gateway`（mock，或开启 `MYSTABX_WITH_CTP` 后接宏源仿真）
- `mystabx-runtime`（Monitor `:8787`）
- studio FastAPI（`127.0.0.1:8000`）
- `ui/` Vite 静态资源

See `docs/architecture.md` §4。

## 配置

| 文件 | 用途 |
|---|---|
| `config/hongyuan.toml.example` | **宏源 CTP 仿真**连接占位（可入库）；凭证用环境变量或本地覆盖 |
| `config/hongyuan.local.toml` | 本机账号口令（**gitignore**，勿提交） |
| `config/sim.toml` | 历史骨架；新联调优先宏源 example |

复制示例：

```bash
cp deploy/config/hongyuan.toml.example deploy/config/hongyuan.local.toml
# 编辑 user_id / password，或 export MYSTABX_CTP_USER / MYSTABX_CTP_PASSWORD
```

本迁移**不包含** SimNow 渠道。CTP SDK 头文件在 `platform/ctp-gateway/third_party/ctp/include/`；macOS framework 二进制放同目录 `lib/`（默认不入库，见该目录 README）。

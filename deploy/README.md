# deploy

本机 / 试点部署说明（v0.6.x 骨架）。默认形态：浏览器 Vue + 本机 C++ 后端（REST / WebSocket）。

## 配置

| 文件 | 用途 |
| --- | --- |
| `config/hongyuan.toml.example` | **宏源 CTP 仿真**连接占位（可入库）；凭证用环境变量或本地覆盖 |
| `config/hongyuan.local.toml` | 本机账号 / AppID / 授权码（**gitignore**，勿提交） |

```bash
cp deploy/config/hongyuan.toml.example deploy/config/hongyuan.local.toml
# 编辑 user_id / password / app_id / auth_code
# 或 export MYSTABX_CTP_USER MYSTABX_CTP_PASSWORD MYSTABX_CTP_APP_ID MYSTABX_CTP_AUTH_CODE
```

对接字段说明：[docs/brokers/ctp-hongyuan.md](../docs/brokers/ctp-hongyuan.md)。  
CTP SDK：[third_party/ctp/README.md](../third_party/ctp/README.md)。

# third_party

第三方依赖。CTP 官方库与头文件放于此（许可证随厂商要求）。

## CTP

子目录：`ctp/`

| 内容 | 入库？ |
| --- | --- |
| `include/` 头文件、`README*`、`PrivacyNotice/` | 是 |
| `macos-universal/lib/*.framework`、`linux-x86_64/lib/*.so`、`*.dylib`、`*.dll` | **否**（本地放置，见根 `.gitignore`） |

`gateway/`（目标名 `mystabx-gateway`）是理想状态下唯一直接 `#include` CTP 头的模块。  
对接宏源见 [docs/brokers/ctp-hongyuan.md](../docs/brokers/ctp-hongyuan.md)；安装说明见 [ctp/README.md](ctp/README.md)。

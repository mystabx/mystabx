# third_party

第三方依赖占位。CTP 官方库与头文件放于此（许可证随厂商要求）。

规划子目录：`ctp/`（头文件可入库；framework / `.so` / `.dll` 本地放置，见根 `.gitignore`）。

`gateway/` 是理想状态下唯一直接 `#include` CTP 头的模块。

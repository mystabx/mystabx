# gateway

CTP Md/Td API 封装：登录、订阅、报撤单、重连与回调入队。

- 目录名：`gateway/`（不加 `ctp-` 前缀）
- 模块/目标名约定：`mystabx-gateway`（不加 `ctp-` 前缀）
- 理想状态：仓库内唯一直接依赖 CTP 头文件的模块
- CTP SDK 放置于仓库根 `third_party/`（见该目录 README）

本阶段仅目录骨架与占位 `CMakeLists.txt`，无业务实现。

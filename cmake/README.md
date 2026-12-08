# cmake

C++ 构建辅助。仓库根已有 `CMakeLists.txt`：

| 选项 | 默认 | 说明 |
| --- | --- | --- |
| `MYSTABX_BUILD_GATEWAY` | `ON` | 构建 `gateway/`（目标名约定 `mystabx-gateway`） |
| `MYSTABX_WITH_CTP` | `OFF` | 链接 `third_party/ctp`；OFF 时不要求二进制库 |

`MYSTABX_CTP_ROOT` 默认为 `${CMAKE_SOURCE_DIR}/third_party/ctp`。

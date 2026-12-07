# mystabx-gateway

唯一允许链接 CTP SDK 的 C++ 模块。目录名 `gateway/`，可执行文件 `mystabx-gateway`（**不加** `ctp-` 前缀）。

本阶段为**依赖迁入 + 骨架**：mock 回调队列可编译运行；完整 Md/Td 交易逻辑后续阶段再接。

## 布局

```text
gateway/
├── CMakeLists.txt
├── include/mystabx/gateway/   # 公开头
├── src/                       # mock 骨架实现
└── third_party/ctp/           # 官方 SDK（头文件入库；framework/.so 本地放置）
```

## 构建（mock，默认）

在仓库根：

```bash
cmake -S . -B build -DMYSTABX_BUILD_GATEWAY=ON
cmake --build build --target mystabx-gateway
./build/gateway/mystabx-gateway
```

## 启用真实 CTP SDK

1. 确认头文件已在 `gateway/third_party/ctp/include/`（仓库已带）。
2. **macOS：** 将官方 `thostmduserapi_se.framework`、`thosttraderapi_se.framework` 放到  
   `gateway/third_party/ctp/lib/`（保留 framework 内符号链接；该目录默认 gitignore）。  
   本机参考来源示例：`Stabx/v-c++/mystabx/_docs/ctp/lib/` 或官方包  
   `TraderapiMduserapi_6.7.13_MacOS.zip`。
3. **Linux x86_64：** 将 `libthostmduserapi_se.so`、`libthosttraderapi_se.so` 放到  
   `gateway/third_party/ctp/linux-x86_64/lib/`。
4. 配置并构建：

```bash
cmake -S . -B build -DMYSTABX_WITH_CTP=ON
cmake --build build --target mystabx-gateway
```

缺头文件时 CMake 直接失败；缺二进制时给出 WARNING，仍可先编 mock 路径（未定义 `MYSTABX_WITH_CTP` 时）。

细节见 [`third_party/ctp/README.md`](./third_party/ctp/README.md)。异步回调约束见 [`docs/ctp-async-risks.md`](../docs/ctp-async-risks.md)。

## Xcode

Swift App 工程（`mystabx.xcodeproj`）**不**直接链 CTP。若要在 Xcode 侧调试 gateway：

- 用上述 CMake 生成 `compile_commands.json` / 可执行文件；或
- 新建 External Build System / 自定义 target 指向 `mystabx-gateway`；Framework Search Paths 指向  
  `gateway/third_party/ctp/lib`，Headers 指向 `gateway/third_party/ctp/include`。

引擎 / 客户端 target 禁止加入这些路径。

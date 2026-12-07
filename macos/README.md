# mystabx macOS 客户端（AppKit）

原生 Mac 壳：`Swift + AppKit` 为主；`SharedOptional/` 仅预留可选共享/Catalyst 位，**不是** iOS/UIKit 工程。

仓库根目录的 C++20 模块与 CMake 构建保持不变；本目录用 Xcode 同进程链接所选 C++ 源（当前接入 `catalog`）。

## 打开与构建

```bash
open macos/Mystabx.xcodeproj
```

或命令行：

```bash
cd macos
xcodebuild -scheme Mystabx -configuration Debug -derivedDataPath build build
```

产物：`macos/build/Build/Products/Debug/Mystabx.app`

## Targets / Groups

| Target | 类型 | 职责 |
|---|---|---|
| `Mystabx` | macOS App | Swift AppKit 窗口壳 |
| `MystabxBridge` | 静态库 | ObjC++ 薄桥（`MystabxBridge.mm`） |
| `MystabxCppCore` | 静态库 | C ABI + 引用仓库 `catalog/src/catalog.cpp` |

Xcode Groups：`Mystabx` / `MystabxBridge` / `CppCore` / `SharedOptional`，避免把整个仓库塞进一个 target。

## Swift → C++ 调用链

1. Swift：`MystabxBridge.coreVersion()` / `catalogSmoke(withRoot:)`
2. ObjC++：`MystabxBridge.mm`
3. C ABI：`CppCore/mystabx_abi.{hpp,cpp}`
4. C++：`mystabx::catalog::Catalog`

## 与 CMake 的关系

日常 C++ CLI（`mystabx-runtime` / `mystabx-gateway`）仍用根目录 CMake。  
Mac App 在 Xcode 内编译一份所需静态库；后续可再加 External Project / 预构建 `.a`，不必推倒重写。

## 已知限制

- 仅窗口级壳 + 桥接冒烟，无业务盯盘/下单 UI。
- 暂未接入 `engine` / `runtime` / `gateway` 全量源；Gateway 命名不加 `ctp-` 前缀。
- App Sandbox 关闭（便于后续本机 IPC）；签名为 Automatic。

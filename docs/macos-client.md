# mystabx macOS 客户端

| 项 | 内容 |
|---|---|
| 文档版本 | v0.1.1 |
| 日期 | 2026-12-07（Asia/Shanghai） |
| 状态 | 可编译骨架已落地；业务 UI 未做 |
| 配套 | [产品设计](./product-design.md) · [架构设计](./architecture.md) · [仓库说明](../README.md) |

---

## 1. 定位

- **原生 Mac 客户端**：Swift + **AppKit** 为主。
- **UIKit / Catalyst**：仅在仓库根 `SharedOptional/` 预留可选共享位，**不是** iOS 工程。
- **C++20 核心保留**：根目录 CMake 模块（`engine` / `runtime` / `gateway` 等）不推倒；Mac App 同进程经薄桥调用所选库。
- **并行落地**：不依赖、不恢复 Vue/Web `ui/`；Gateway 仍名 `gateway` / `mystabx-gateway`（不加 `ctp-` 前缀）。

---

## 2. 目录（仓库根）

```text
mystabx/                      # 仓库根 = Xcode 工程根
├── Mystabx.xcodeproj/        # 在此打开
├── Mystabx/                  # Swift AppKit 应用
├── MystabxBridge/            # ObjC++ 薄桥
├── CppCore/                  # C ABI + 引用仓库 C++ 源（当前 catalog）
├── SharedOptional/           # UIKit/Catalyst 预留说明（非 iOS target）
├── engine/ backtest/ …       # 既有 C++20 / CMake 模块（勿与上列混淆）
└── …
```

Xcode Groups 与上表对齐；不要把整个 C++ 树塞进一个 target。

---

## 3. 用 Xcode 打开 / 构建

```bash
open /Users/x/Documents/mystabx/Mystabx.xcodeproj
```

命令行（DerivedData 与 CMake 的 `build/` 分开）：

```bash
cd /Users/x/Documents/mystabx
xcodebuild -scheme Mystabx -configuration Debug -derivedDataPath DerivedData build
```

产物：`DerivedData/Build/Products/Debug/Mystabx.app`（`DerivedData/` 已 gitignore）。

C++ CLI 仍用根 CMake：

```bash
cmake -S . -B build && cmake --build build --target mystabx-runtime mystabx-gateway -j
```

---

## 4. 桥接如何调 C++

```text
Swift (AppKit)
  → MystabxBridge.coreVersion() / catalogSmoke(withRoot:)
  → MystabxBridge.mm (ObjC++)
  → mystabx_abi.cpp (C ABI)
  → mystabx::catalog::Catalog（仓库 catalog/）
```

最小符号：`mystabx_core_version()`（返回 `"0.4.2"`）与 `mystabx_catalog_smoke()`。

后续扩展：在 `MystabxCppCore` 中按需追加 `engine` / `runtime` 等源或链接 CMake 产出的静态库；仍经 Bridge，勿让 Swift 直接 `#include` C++。

---

## 5. 已知限制

- 仅窗口级壳 + 桥接冒烟，无盯盘 / 下单 / 策略业务 UI。
- 未全量接入 `engine` / `runtime` / `gateway`。
- App Sandbox 关闭，便于本机 IPC；签名 Automatic。
- `DerivedData/` / `build/` 为本地产物，勿提交。

---

## 6. 变更记录

| 版本 | 日期 | 说明 |
|---|---|---|
| v0.1.1 | 2026-12-07 | Xcode 工程上移仓库根；去掉嵌套 `macos/` |
| v0.1.0 | 2026-12-07 | 首版：AppKit 壳、ObjC++ 桥、catalog 冒烟 |

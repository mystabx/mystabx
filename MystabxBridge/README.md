# MystabxBridge

ObjC++ 薄桥预留目录（尚未接入编译 target）。

规划调用链：

```text
Swift UI
  → MystabxBridge (ObjC++)
  → CppCore C ABI
  → 未来 C++ 核心模块
```

接入时：在此放入 `.h` / `.mm`，并在 `mystabx.xcodeproj` 中为对应 target 增加 membership；不要让 Swift 直接 `#include` C++。

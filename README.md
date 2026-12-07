# mystabx

原生 macOS 客户端仓库（Swift；产品方向 AppKit + 可选 C++ 桥）。根目录即 Xcode 工程根。

## 打开 / 构建

```bash
open /Users/x/Documents/mystabx/mystabx.xcodeproj
```

```bash
cd /Users/x/Documents/mystabx
xcodebuild -scheme mystabx -configuration Debug -derivedDataPath DerivedData build
```

## 布局

| 路径 | 说明 |
|---|---|
| [`mystabx.xcodeproj/`](./mystabx.xcodeproj/) | Xcode 工程（scheme `mystabx`） |
| [`Mystabx/`](./Mystabx/) | App 源码：`App/`（Auth、Shell 双层顶栏 / Dashboard、Login）+ `Resources/` |
| [`docs/auth-client.md`](./docs/auth-client.md) | 本地登录 / 远程鉴权预留 |
| [`MystabxBridge/`](./MystabxBridge/) · [`CppCore/`](./CppCore/) | C++/ObjC++ 桥接预留（未编入 target） |
| [`SharedOptional/`](./SharedOptional/) | UIKit/Catalyst 预留（非 iOS 工程） |
| [`mystabxTests/`](./mystabxTests/) · [`mystabxUITests/`](./mystabxUITests/) | 测试 |
| [`docs/`](./docs/) | 设计文档（不进编译） |
| [`brand/`](./brand/) | 品牌资源（不进编译） |
| [LICENSE](./LICENSE) | MIT No Attribution |

macOS 客户端说明见 [`docs/macos-client.md`](./docs/macos-client.md)。远程：Gitee 主库 + GitHub 镜像。

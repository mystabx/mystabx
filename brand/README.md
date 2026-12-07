# mystabx brand

本地设计稿与运行时品牌资源。说明：仓库业务代码曾重置，表中 `ui/public/brand/` 为历史对应关系，仅作参考。

| 源文件 | 历史 UI 路径 (`ui/public/brand/`) | 用途 |
|---|---|---|
| `mystabx-icon-app.jpg` | `icon.png` / `icon.jpg` | App 图标设计稿（蓝底白 M，含白边圆角底板，勿直接进 Assets） |
| `mystabx-icon-app-fullbleed.png` | — | **全出血**蓝底 + 白 M（去中间圆角白框）；`AppIcon.appiconset` 各尺寸同源缩放 |
| `mystabx-wordmark-light.png` | `wordmark-light.png` | **运行时**透明底：深色背景（登录左栏、深色表单） |
| `mystabx-wordmark-dark.png` | `wordmark-dark.png` | **运行时**透明底：浅色背景（登录右栏浅色） |
| `mystabx-wordmark-light.jpg` | — | 设计稿备份（白底，勿直接用于登录 UI） |
| `mystabx-wordmark-dark.jpg` | — | 设计稿备份（深色底，勿直接用于登录 UI） |

macOS App 图标写入 `Mystabx/Resources/Assets.xcassets/AppIcon.appiconset/`（16–512 及 @2x；**同一张**全出血 master 缩放为 **RGBA** PNG；系统再遮罩）。预览 512pt 应对齐红框校对：无白边圆角框。工程显式 `CFBundleIconName/File=AppIcon`。若 Dock 仍是系统占位格，检查是否有无 `Assets.car` / `AppIcon.icns` 的旧 DerivedData 副本仍被 Launch Services 索引，删掉坏副本后 clean build 并重新固定到 Dock。

`AccentColor.colorset`：品牌蓝 `#2647D2`（浅色）/ 略提亮（深色），与 AppIcon 底板一致；终端强调色用 `Color.accentColor`。

登录 / 顶栏字标：`WordmarkLight`（深色底）/ `WordmarkDark`（浅色底）透明 PNG；随主题切换。JPG 仅作设计稿备份。

| （由 light PNG 派生） | `wordmark-on-brand.png` | 顶栏左侧 Logo 槽内居中：白字 + 红 X，无白底徽章 |

# mystabx brand

本地设计稿与运行时品牌资源。说明：仓库业务代码曾重置，表中 `ui/public/brand/` 为历史对应关系，仅作参考。

| 源文件 | 历史 UI 路径 (`ui/public/brand/`) | 用途 |
|---|---|---|
| `mystabx-icon-app.jpg` | `icon.png` / `icon.jpg` | App 图标设计稿（蓝底白 M，已带 squircle） |
| `mystabx-icon-app-fullbleed.png` | — | 由 JPG 派生的全出血方图；生成 `AppIcon.appiconset` 用 |
| `mystabx-wordmark-light.png` | `wordmark-light.png` | **运行时**透明底：深色背景（登录左栏、深色表单） |
| `mystabx-wordmark-dark.png` | `wordmark-dark.png` | **运行时**透明底：浅色背景（登录右栏浅色） |
| `mystabx-wordmark-light.jpg` | — | 设计稿备份（白底，勿直接用于登录 UI） |
| `mystabx-wordmark-dark.jpg` | — | 设计稿备份（深色底，勿直接用于登录 UI） |

macOS App 图标写入 `Mystabx/Resources/Assets.xcassets/AppIcon.appiconset/`（16–512 及 @2x 全出血 PNG；系统再遮罩）。勿再叠边框。

登录字标写入 `Mystabx/Resources/Assets.xcassets/WordmarkLight|Dark.imageset/`，使用透明底 PNG（自历史 `ui/public/brand/wordmark-*.png` @ `2f2506c` 恢复）。JPG 仅作设计稿备份。

| （由 light PNG 派生） | `wordmark-on-brand.png` | 顶栏左侧 Logo 槽内居中：白字 + 红 X，无白底徽章 |

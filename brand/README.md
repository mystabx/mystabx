# mystabx brand

本地设计稿源文件（JPG 预览）。说明：仓库业务代码已重置，下表中的 `ui/public/brand/` 等路径为历史对应关系，仅作参考。

| 源文件 | 历史 UI 路径 (`ui/public/brand/`) | 用途 |
|---|---|---|
| `mystabx-icon-app.jpg` | `icon.png` / `icon.jpg` | App 图标设计稿（蓝底白 M，已带 squircle） |
| `mystabx-icon-app-fullbleed.png` | — | 由 JPG 派生的全出血方图；生成 `AppIcon.appiconset` 用 |
| `mystabx-wordmark-light.jpg` | `wordmark-light.png` | 深色背景（登录左栏、深色表单、顶栏白底徽章） |
| `mystabx-wordmark-dark.jpg` | `wordmark-dark.png` | 浅色背景（登录右栏浅色模式、工作台浅色） |

macOS App 图标写入 `Mystabx/Resources/Assets.xcassets/AppIcon.appiconset/`（16–512 及 @2x 全出血 PNG；系统再遮罩）。勿再叠边框。

运行时优先使用透明底 PNG；JPG 为设计稿备份。顶栏蓝底上用白底徽章包住 wordmark，保证蓝/红品牌色可读。

| （由 light PNG 派生） | `wordmark-on-brand.png` | 顶栏左侧 Logo 槽内居中：白字 + 红 X，无白底徽章 |

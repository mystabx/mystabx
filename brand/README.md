# mystabx brand

设计稿与运行时品牌资源的**规范包**（从历史 `brand/` + 原 `Mystabx/Resources` AppIcon / AccentColor 恢复；不恢复 Swift 客户端工程）。

品牌蓝：`#2647D2`（浅色）/ 略提亮（深色），见 `accent/Contents.json`。

## 源文件

| 文件 | 用途 |
| --- | --- |
| `mystabx-icon-app.jpg` | App 图标设计稿（蓝底白 M，含白边圆角底板，勿直接当 favicon） |
| `mystabx-icon-app-fullbleed.png` | **全出血**蓝底 + 白 M（去中间圆角白框）；各尺寸图标同源缩放 |
| `mystabx-wordmark-light.png` | **运行时**透明底：深色背景 |
| `mystabx-wordmark-dark.png` | **运行时**透明底：浅色背景 |
| `mystabx-lettermark.png` | 自字标裁切的品牌字母标（红笔触 X；非蓝底 M AppIcon） |
| `mystabx-wordmark-light.jpg` | 设计稿备份（白底） |
| `mystabx-wordmark-dark.jpg` | 设计稿备份（深色底） |

## AppIcon 尺寸包

| 路径 | 说明 |
| --- | --- |
| `appicon/` | 原 macOS `AppIcon.appiconset` 各尺寸 RGBA PNG + `Contents.json`（16–512 及 @2x） |
| `accent/Contents.json` | 品牌强调色（原 `AccentColor.colorset`） |

Vue / 浏览器侧：侧栏与 hero 右侧只用字标 PNG（`ui/public/brand-wordmark-*.png`，hero 不叠字母标）。favicon / apple-touch-icon 使用字标裁切的 **BX + 红笔触** 字母标（`mystabx-lettermark.png` → `ui/public/favicon.png` / `apple-touch-icon.png`），不用蓝底白 M 的 `appicon/`。页脚小标同字母标。远期若做桌面壳，可从 `appicon/` 与字标 PNG 派生，无需 Swift 资源树。

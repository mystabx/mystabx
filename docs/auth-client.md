# mystabx 客户端鉴权（本地 + 远程预留）

| 项 | 内容 |
|---|---|
| 文档版本 | v0.1.18 |
| 日期 | 2026-12-08（Asia/Shanghai） |
| 状态 | 本地哈希校验已落地；登录后 Fincept 双层顶栏 + Dashboard（无全局 ticker）；无栏 + 主题偏好；远程仅为 stub |
| 配套 | [macOS 客户端](./macos-client.md) · [产品设计](./product-design.md) · [架构设计](./architecture.md) |

---

## 1. 目标

1. 冷启动先进入登录页；校验成功进入 Fincept 双层顶栏主壳（演示数据；LOGOUT 回登录）。  
2. **本地**用户信息校验：种子用户 + 可选 Application Support 覆盖文件。  
3. **口令不明文落盘**：本地存 HMAC-SHA256 十六进制哈希。  
4. 预留远程协议层（`AuthService` / `RemoteAuthClientStub`），传输与存储须加密（TLS + 哈希/KDF）。

---

## 2. UI 对照来源

| 历史文件 | Commit | 说明 |
|---|---|---|
| `ui/src/views/auth/LoginView.vue` | `2f2506c`（登录气质定稿附近；同页亦见于 `51a00e8` / `47f80a2`） | 左右分栏、品牌文案、表单、主按钮 |
| `ui/src/styles/auth-page.css` | `2f2506c` | 金色分割比栏宽、深蓝品牌渐变、`#1677ff` 主按钮 |
| `ui/src/styles/auth-base.css` | `2f2506c` | 认证页基础样式 |
| `ui/src/stores/auth.ts` | `2f2506c` | 历史 mock：`owner` / `mystabx` |

原生实现：`Mystabx/App/Views/LoginView.swift`（SwiftUI），品牌字标来自透明底 `brand/mystabx-wordmark-*.png` → Assets `WordmarkLight` / `WordmarkDark`（JPG 仅设计稿备份）。

窗口：`mystabxApp` 使用 `.windowStyle(.hiddenTitleBar)`；登录与登录后主页均由 `LoginWindowChrome` 打开 `titlebarAppearsTransparent` + `fullSizeContentView`，保留红绿灯与背景拖拽。

主题：`AppThemeController`（`UserDefaults` 键 `mystabx_theme` = `light`|`dark`，默认 `dark`），登录页右上角按钮即时切换；对照历史 Vue `ui/src/stores/theme.ts`。

---

## 3. 协议层形状

```text
UI (LoginView)
  → AuthSessionController
      → AuthService.authenticate(AuthCredentials) → AuthSessionToken
            ├─ LocalAuthService      （本阶段默认）
            └─ RemoteAuthClientStub  （未配置则 remoteNotConfigured）
```

| 类型 / 协议 | 职责 |
|---|---|
| `AuthCredentials` | `username` + `password`；预留 `passwordProof` / `clientChallenge` |
| `AuthSessionToken` | `AuthenticatedUser` + 本地 `sessionID`（非 JWT） |
| `AuthService` | `authenticate(_:)` 异步校验 |
| `AuthServiceFactory` | `local` / `remote` 切换点（当前固定 local） |
| `PasswordHasher` | `HMAC-SHA256(pepper, salt \|\| password)` → hex |
| `LocalUserStore` | 种子用户 + `~/Library/Application Support/mystabx/local-users.json` |

### 远程演进（本阶段不实现网络）

1. **传输**：仅 HTTPS / TLS。  
2. 优先 `GET /auth/challenge` → salt/nonce，再 `POST /auth/login` 提交 `passwordProof`（或等价 challenge/hash 字段），避免明文口令落日志。  
3. **服务端存储**：Argon2id（或等价）口令哈希；refresh 只存哈希。  
4. 客户端会话令牌进 **Keychain**；禁止把口令写入 UserDefaults / 文件。

---

## 4. 本地账号如何配置

### 4.1 内置种子（默认可登录）

| 用户名 | 演示密码 | salt | 算法 |
|---|---|---|---|
| `owner` | `mystabx` | `owner-seed-v1` | HMAC-SHA256，pepper=`mystabx.local.v1` |

仓库内只提交哈希，不提交明文密码文件。

### 4.2 覆盖文件（可选）

路径：`~/Library/Application Support/mystabx/local-users.json`

```json
[
  {
    "id": "u-alice",
    "username": "alice",
    "displayName": "Alice",
    "status": "active",
    "passwordSalt": "alice-salt-v1",
    "passwordHash": "<64-char-hex-hmac-sha256>",
    "challengeAlgorithm": "hmac-sha256"
  }
]
```

同名用户会覆盖种子记录。`passwordHash` 必须为 64 位 hex；明文会被拒绝加载。

生成示例（与客户端一致）：

```bash
python3 - <<'PY'
import hmac, hashlib
pepper = b"mystabx.local.v1"
salt = b"alice-salt-v1"
password = b"your-password"
print(hmac.new(pepper, salt + password, hashlib.sha256).hexdigest())
PY
```

---

## 5. 源码位置

| 路径 | 说明 |
|---|---|
| `Mystabx/App/Auth/` | 模型、协议、本地实现、远程 stub、会话控制器 |
| `Mystabx/App/Theme/AppThemeController.swift` | 深浅色偏好（UserDefaults） |
| `Mystabx/App/Window/LoginWindowChrome.swift` | 登录/主页无栏 / 红绿灯叠层 |
| `Mystabx/App/Views/LoginView.swift` | 登录 UI |
| `Mystabx/App/Views/RootView.swift` | 登录 ↔ 工作台主壳切换 |
| `Mystabx/App/ContentView.swift` | 登录后宿主 → `DashboardShellView` |
| `Mystabx/App/Shell/` | Fincept 双层顶栏 + Dashboard（演示数据；无全局 ticker） |
| `mystabxTests/AuthLocalTests.swift` | 哈希与本地登录单测 |

---

## 6. 变更记录

| 版本 | 日期 | 说明 |
|---|---|---|
| v0.1.18 | 2026-12-08 | 设置/个人资料 P8（见 macos-client v0.9.2） |
| v0.1.17 | 2026-12-08 | 分析族 P7（见 macos-client v0.9.1） |
| v0.1.16 | 2026-12-08 | 量化族 P6（见 macos-client v0.9.0） |
| v0.1.15 | 2026-12-08 | 资讯 P5（见 macos-client v0.8.9） |
| v0.1.14 | 2026-12-08 | 组合 P4（见 macos-client v0.8.8） |
| v0.1.13 | 2026-12-08 | 股指 P3 交易台（见 macos-client v0.8.7） |
| v0.1.12 | 2026-12-08 | 行情 P2 收口（见 macos-client v0.8.6） |
| v0.1.11 | 2026-12-08 | 终端配色降刺眼（见 macos-client v0.8.5） |
| v0.1.10 | 2026-12-08 | Fincept 深黑壳 + 行情页（见 macos-client v0.8.4） |
| v0.1.9 | 2026-12-08 | 工作台 Dashboard 3×3 / Market Pulse 精修（见 macos-client v0.8.3） |
| v0.1.8 | 2026-12-08 | 顶栏菜单/模块热区加大；去掉中间 ticker；主网格随窗自适应；菜单中文化（见 macos-client v0.8.1） |
| v0.1.7 | 2026-12-08 | 登录后双层顶栏（LOGOUT / ⌘K / 模块导航）；Accent 映射截图橙强调 |
| v0.1.6 | 2026-12-07 | 登录成功进入 Fincept 式工作台；恢复 Shell；顶栏可退出 |
| v0.1.5 | 2026-12-07 | 登录成功进入空白画布；移除 Shell；暂停 Fincept 顶栏改造 |
| v0.1.4 | 2026-12-07 | （草案）登录成功进入顶栏模块壳；已撤回 |
| v0.1.3 | 2026-12-07 | 登录成功进入主壳侧栏；源码表曾补 Shell（现已移除） |
| v0.1.2 | 2026-12-07 | 登录后主页同步无栏（与登录窗一致） |
| v0.1.1 | 2026-12-07 | 无栏窗口、透明 PNG 字标、主题切换与表单权重 |
| v0.1.0 | 2026-12-07 | 首版：SwiftUI 登录气质复刻 + 本地 HMAC 校验 + 远程 stub |

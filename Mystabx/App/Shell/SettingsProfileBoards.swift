//
//  SettingsProfileBoards.swift
//  mystabx
//
//  P8 设置 / 个人资料：主题、本地偏好、账号摘要。中文 · 降刺眼 · 无密钥录入。
//

import SwiftUI

// MARK: - Local desk preferences (UserDefaults)

enum LocalDeskPrefs {
    static let pulseKey = "mystabx_pref_pulse"
    static let compactKey = "mystabx_pref_compact"
    static let densityKey = "mystabx_pref_density"

    static var showPulseDefault: Bool {
        get {
            if UserDefaults.standard.object(forKey: pulseKey) == nil { return true }
            return UserDefaults.standard.bool(forKey: pulseKey)
        }
        set { UserDefaults.standard.set(newValue, forKey: pulseKey) }
    }

    static var compactDefault: Bool {
        get { UserDefaults.standard.bool(forKey: compactKey) }
        set { UserDefaults.standard.set(newValue, forKey: compactKey) }
    }

    static var density: String {
        get { UserDefaults.standard.string(forKey: densityKey) ?? "标准" }
        set { UserDefaults.standard.set(newValue, forKey: densityKey) }
    }
}

// MARK: - Settings

struct SettingsBoardView: View {
    let palette: TerminalPalette

    @Environment(AppThemeController.self) private var theme
    @State private var pulse = LocalDeskPrefs.showPulseDefault
    @State private var compact = LocalDeskPrefs.compactDefault
    @State private var density = LocalDeskPrefs.density
    @State private var savedNote: String?

    private let densities = ["紧凑", "标准", "宽松"]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                header("SETTINGS", "设置")

                section("外观", "APPEARANCE") {
                    HStack(spacing: 8) {
                        Text("主题偏好")
                            .font(.system(size: 12, design: .monospaced))
                            .foregroundStyle(palette.secondaryText)
                        Spacer()
                        themeChip("浅色", active: theme.mode == .light) {
                            theme.mode = .light
                        }
                        themeChip("深色", active: theme.mode == .dark) {
                            theme.mode = .dark
                        }
                    }
                    Text("登录页跟随此偏好；主壳终端 chrome 固定深炭/海军（降刺眼）。")
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundStyle(palette.mutedText)
                }

                section("本地偏好", "LOCAL") {
                    toggleRow("默认显示 Market Pulse", isOn: $pulse) {
                        LocalDeskPrefs.showPulseDefault = pulse
                        savedNote = "已保存 Pulse 默认值"
                    }
                    toggleRow("默认 COMPACT 瓷砖", isOn: $compact) {
                        LocalDeskPrefs.compactDefault = compact
                        savedNote = "已保存 COMPACT 默认值"
                    }
                    HStack(spacing: 8) {
                        Text("信息密度")
                            .font(.system(size: 12, design: .monospaced))
                            .foregroundStyle(palette.secondaryText)
                        Spacer()
                        ForEach(densities, id: \.self) { d in
                            Button {
                                density = d
                                LocalDeskPrefs.density = d
                                savedNote = "已保存密度 · \(d)"
                            } label: {
                                Text(d)
                                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                                    .foregroundStyle(density == d ? palette.accent : palette.secondaryText)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .frame(minHeight: 28)
                                    .background(density == d ? palette.accentSoft : palette.panelElevated)
                                    .overlay(Rectangle().stroke(density == d ? palette.accent.opacity(0.7) : palette.border, lineWidth: 1))
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    Text("偏好写入 UserDefaults；打开「工作台」时应用 Pulse/COMPACT 默认。")
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundStyle(palette.mutedText)
                }

                section("凭证", "CREDENTIALS") {
                    kv("本地鉴权", "已启用 · HMAC 口令哈希")
                    kv("远程鉴权", "Stub · 未配置")
                    kv("柜台 / CTP", "未连接")
                    Text("本页不采集、不展示密钥；远程凭证后续走系统钥匙串。")
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundStyle(palette.mutedText)
                }

                section("关于", "ABOUT") {
                    kv("产品", "mystabx")
                    kv("客户端文档", "macos-client v0.9.2")
                    kv("界面语言", "中文（固定）")
                    kv("数据", "演示壳 · 未接 Runtime / CTP")
                }

                if let savedNote {
                    Text(savedNote)
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundStyle(palette.accent)
                }
            }
            .padding(14)
            .frame(maxWidth: 820, alignment: .leading)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(palette.canvas)
        .onAppear {
            pulse = LocalDeskPrefs.showPulseDefault
            compact = LocalDeskPrefs.compactDefault
            density = LocalDeskPrefs.density
        }
    }

    private func header(_ en: String, _ zh: String) -> some View {
        HStack(spacing: 10) {
            Text(en)
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .foregroundStyle(palette.accent)
            Text(zh)
                .font(.system(size: 14, weight: .semibold, design: .monospaced))
                .foregroundStyle(palette.primaryText)
            Spacer()
            Text("DEMO")
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .foregroundStyle(palette.mutedText)
        }
        .padding(.bottom, 4)
    }

    private func section<Content: View>(_ title: String, _ en: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                Rectangle()
                    .fill(palette.accent)
                    .frame(width: 3, height: 12)
                Text(en)
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundStyle(palette.secondaryText)
                Text(title)
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundStyle(palette.mutedText)
                Spacer()
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(palette.panelElevated)
            .overlay(alignment: .bottom) {
                Rectangle().fill(palette.hairline).frame(height: 1)
            }

            VStack(alignment: .leading, spacing: 12) {
                content()
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(palette.panel)
            .overlay(Rectangle().stroke(palette.border, lineWidth: 1))
        }
    }

    private func themeChip(_ title: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 11, weight: .bold, design: .monospaced))
                .foregroundStyle(active ? palette.accent : palette.secondaryText)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .frame(minHeight: 30)
                .background(active ? palette.accentSoft : palette.panelElevated)
                .overlay(Rectangle().stroke(active ? palette.accent.opacity(0.75) : palette.border, lineWidth: 1))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func toggleRow(_ title: String, isOn: Binding<Bool>, onChange: @escaping () -> Void) -> some View {
        HStack {
            Text(title)
                .font(.system(size: 12, design: .monospaced))
                .foregroundStyle(palette.secondaryText)
            Spacer()
            Toggle("", isOn: Binding(
                get: { isOn.wrappedValue },
                set: { newValue in
                    isOn.wrappedValue = newValue
                    onChange()
                }
            ))
            .labelsHidden()
            .toggleStyle(.switch)
        }
    }

    private func kv(_ k: String, _ v: String) -> some View {
        HStack(alignment: .top) {
            Text(k)
                .font(.system(size: 12, design: .monospaced))
                .foregroundStyle(palette.secondaryText)
                .frame(width: 100, alignment: .leading)
            Text(v)
                .font(.system(size: 12, design: .monospaced))
                .foregroundStyle(palette.primaryText)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

// MARK: - Profile

struct ProfileBoardView: View {
    let palette: TerminalPalette

    @Environment(AuthSessionController.self) private var session

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 10) {
                    Text("PROFILE")
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundStyle(palette.accent)
                    Text("个人资料")
                        .font(.system(size: 14, weight: .semibold, design: .monospaced))
                        .foregroundStyle(palette.primaryText)
                    Spacer()
                    Text("本机单操作者")
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundStyle(palette.mutedText)
                }

                section("账号摘要", "ACCOUNT") {
                    if let user = session.session?.user {
                        avatarRow(user.displayName, user.username)
                        kv("用户 ID", user.id)
                        kv("用户名", user.username)
                        kv("显示名", user.displayName)
                    } else {
                        Text("未登录会话")
                            .font(.system(size: 12, design: .monospaced))
                            .foregroundStyle(palette.mutedText)
                    }
                }

                section("会话", "SESSION") {
                    if let token = session.session {
                        kv("会话 ID", shortID(token.sessionID))
                        kv("签发时间", format(token.issuedAt))
                        kv("存储", "UserDefaults 元数据 · 口令不落盘")
                        kv("远程", "未启用（Stub）")
                    } else {
                        Text("无会话")
                            .font(.system(size: 12, design: .monospaced))
                            .foregroundStyle(palette.mutedText)
                    }
                }

                section("权限口径", "SCOPE") {
                    kv("角色模型", "本机单操作者 · 无机构 RBAC")
                    kv("禁止页面", "用户/角色/菜单 ACL/租户管理")
                    Text("与产品/架构 R 铁律一致；本页仅摘要，不提供机构账号管理。")
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundStyle(palette.mutedText)
                }

                Button {
                    session.logout()
                } label: {
                    Text("退出登录")
                        .font(.system(size: 12, weight: .bold, design: .monospaced))
                        .foregroundStyle(palette.up)
                        .frame(maxWidth: .infinity, minHeight: 36)
                        .background(palette.up.opacity(0.12))
                        .overlay(Rectangle().stroke(palette.up.opacity(0.7), lineWidth: 1))
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .frame(maxWidth: 280)
            }
            .padding(14)
            .frame(maxWidth: 820, alignment: .leading)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(palette.canvas)
    }

    private func section<Content: View>(_ title: String, _ en: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                Rectangle()
                    .fill(palette.accent)
                    .frame(width: 3, height: 12)
                Text(en)
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundStyle(palette.secondaryText)
                Text(title)
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundStyle(palette.mutedText)
                Spacer()
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(palette.panelElevated)
            .overlay(alignment: .bottom) {
                Rectangle().fill(palette.hairline).frame(height: 1)
            }

            VStack(alignment: .leading, spacing: 12) {
                content()
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(palette.panel)
            .overlay(Rectangle().stroke(palette.border, lineWidth: 1))
        }
    }

    private func avatarRow(_ display: String, _ username: String) -> some View {
        HStack(spacing: 12) {
            ZStack {
                Rectangle()
                    .fill(palette.accentSoft)
                    .frame(width: 48, height: 48)
                    .overlay(Rectangle().stroke(palette.accent.opacity(0.6), lineWidth: 1))
                Text(String(display.prefix(1)).uppercased())
                    .font(.system(size: 18, weight: .bold, design: .monospaced))
                    .foregroundStyle(palette.accent)
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(display)
                    .font(.system(size: 16, weight: .semibold, design: .monospaced))
                    .foregroundStyle(palette.primaryText)
                Text("@\(username)")
                    .font(.system(size: 12, design: .monospaced))
                    .foregroundStyle(palette.secondaryText)
            }
            Spacer()
        }
    }

    private func kv(_ k: String, _ v: String) -> some View {
        HStack(alignment: .top) {
            Text(k)
                .font(.system(size: 12, design: .monospaced))
                .foregroundStyle(palette.secondaryText)
                .frame(width: 100, alignment: .leading)
            Text(v)
                .font(.system(size: 12, design: .monospaced))
                .foregroundStyle(palette.primaryText)
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func shortID(_ id: String) -> String {
        if id.count <= 12 { return id }
        return String(id.prefix(8)) + "…" + String(id.suffix(4))
    }

    private func format(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "zh_CN")
        f.timeZone = TimeZone(identifier: "Asia/Shanghai")
        f.dateFormat = "yyyy-MM-dd HH:mm:ss zzz"
        return f.string(from: date)
    }
}

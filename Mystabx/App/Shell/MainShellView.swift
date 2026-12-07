//
//  MainShellView.swift
//  mystabx
//
//  Post-login main chrome: sidebar menu (product-design §5.3) + content area.
//  Keeps frameless window + theme + local session; placeholders only.
//

import SwiftUI

struct MainShellView: View {
    @Environment(AuthSessionController.self) private var session
    @Environment(AppThemeController.self) private var theme

    @State private var selection: MainRoute = .workbench
    @State private var columnVisibility: NavigationSplitViewVisibility = .all

    private var isDark: Bool { theme.mode == .dark }

    var body: some View {
        NavigationSplitView(columnVisibility: $columnVisibility) {
            sidebar
                .navigationSplitViewColumnWidth(min: 200, ideal: 228, max: 280)
        } detail: {
            PlaceholderPageView(route: selection)
                .toolbar(.hidden, for: .windowToolbar)
        }
        .navigationSplitViewStyle(.balanced)
        .background(shellBackground)
        .tint(accent)
    }

    // MARK: - Sidebar

    private var sidebar: some View {
        VStack(spacing: 0) {
            sidebarHeader
                .padding(.top, 36) // clear traffic lights
                .padding(.horizontal, 14)
                .padding(.bottom, 12)

            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    ForEach(MainMenuSection.allCases) { section in
                        sectionBlock(section)
                    }
                }
                .padding(.horizontal, 10)
                .padding(.bottom, 12)
            }

            Divider()
                .overlay(dividerColor)

            sidebarFooter
                .padding(.horizontal, 12)
                .padding(.vertical, 12)
        }
        .background(sidebarBackground)
    }

    private var sidebarHeader: some View {
        HStack(spacing: 10) {
            Image(isDark ? "WordmarkLight" : "WordmarkDark")
                .resizable()
                .scaledToFit()
                .frame(height: 22)
                .frame(maxWidth: 140, alignment: .leading)

            Spacer(minLength: 0)
        }
    }

    private func sectionBlock(_ section: MainMenuSection) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            if !section.isFlat {
                Text(section.title)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(sectionLabel)
                    .padding(.horizontal, 8)
                    .padding(.top, 2)
                    .padding(.bottom, 2)
            }

            ForEach(section.routes) { route in
                sidebarItem(route, emphasizeTitle: section.isFlat ? section.title : route.title)
            }
        }
    }

    private func sidebarItem(_ route: MainRoute, emphasizeTitle: String) -> some View {
        let selected = selection == route
        return Button {
            selection = route
        } label: {
            HStack(spacing: 10) {
                Image(systemName: route.systemImage)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(selected ? accent : iconMuted)
                    .frame(width: 18)
                Text(emphasizeTitle)
                    .font(.system(size: 13, weight: selected ? .semibold : .medium))
                    .foregroundStyle(selected ? primaryText : secondaryText)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(selected ? accent.opacity(isDark ? 0.18 : 0.12) : Color.clear)
            )
            .overlay(alignment: .leading) {
                if selected {
                    RoundedRectangle(cornerRadius: 2)
                        .fill(accent)
                        .frame(width: 3, height: 18)
                        .padding(.leading, 2)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(emphasizeTitle)
    }

    private var sidebarFooter: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "person.crop.circle")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(accent)
                VStack(alignment: .leading, spacing: 2) {
                    Text(session.session?.user.displayName ?? session.session?.user.username ?? "本地用户")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(primaryText)
                        .lineLimit(1)
                    Text("本机单操作者")
                        .font(.system(size: 11))
                        .foregroundStyle(mutedText)
                }
                Spacer(minLength: 0)
            }

            HStack(spacing: 8) {
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        theme.toggle()
                    }
                } label: {
                    Label(theme.mode.toggleHelp, systemImage: theme.mode.toggleSystemImage)
                        .labelStyle(.iconOnly)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(secondaryText)
                        .frame(width: 32, height: 32)
                        .background(chipBackground)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                }
                .buttonStyle(.plain)
                .help(theme.mode.toggleHelp)

                Button {
                    session.logout()
                } label: {
                    Text("退出登录")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(secondaryText)
                        .frame(maxWidth: .infinity)
                        .frame(height: 32)
                        .background(chipBackground)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                }
                .buttonStyle(.plain)
                .help("退出本地会话")
            }
        }
    }

    // MARK: - Colors

    private var accent: Color {
        Color(red: 22 / 255, green: 119 / 255, blue: 1)
    }

    private var primaryText: Color {
        isDark
            ? Color(red: 241 / 255, green: 245 / 255, blue: 249 / 255)
            : Color(red: 15 / 255, green: 23 / 255, blue: 42 / 255)
    }

    private var secondaryText: Color {
        isDark
            ? Color(red: 203 / 255, green: 213 / 255, blue: 225 / 255)
            : Color(red: 51 / 255, green: 65 / 255, blue: 85 / 255)
    }

    private var mutedText: Color {
        isDark
            ? Color(red: 148 / 255, green: 163 / 255, blue: 184 / 255)
            : Color(red: 100 / 255, green: 116 / 255, blue: 139 / 255)
    }

    private var sectionLabel: Color {
        isDark
            ? Color(red: 100 / 255, green: 116 / 255, blue: 139 / 255)
            : Color(red: 148 / 255, green: 163 / 255, blue: 184 / 255)
    }

    private var iconMuted: Color {
        isDark
            ? Color(red: 125 / 255, green: 211 / 255, blue: 252 / 255).opacity(0.75)
            : Color(red: 22 / 255, green: 119 / 255, blue: 1).opacity(0.75)
    }

    private var dividerColor: Color {
        isDark
            ? Color(red: 96 / 255, green: 165 / 255, blue: 250 / 255).opacity(0.12)
            : Color(red: 226 / 255, green: 232 / 255, blue: 240 / 255)
    }

    private var chipBackground: some View {
        RoundedRectangle(cornerRadius: 8)
            .fill(
                isDark
                    ? Color(red: 15 / 255, green: 23 / 255, blue: 42 / 255).opacity(0.75)
                    : Color.white.opacity(0.92)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(
                        isDark
                            ? Color(red: 96 / 255, green: 165 / 255, blue: 250 / 255).opacity(0.14)
                            : Color(red: 226 / 255, green: 232 / 255, blue: 240 / 255),
                        lineWidth: 1
                    )
            )
    }

    private var sidebarBackground: some View {
        Group {
            if isDark {
                LinearGradient(
                    colors: [
                        Color(red: 7 / 255, green: 17 / 255, blue: 31 / 255),
                        Color(red: 12 / 255, green: 31 / 255, blue: 61 / 255).opacity(0.92),
                        Color(red: 10 / 255, green: 22 / 255, blue: 40 / 255)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            } else {
                Color(red: 241 / 255, green: 245 / 255, blue: 249 / 255)
            }
        }
        .ignoresSafeArea()
    }

    private var shellBackground: some View {
        Group {
            if isDark {
                Color(red: 11 / 255, green: 18 / 255, blue: 32 / 255)
            } else {
                Color(red: 248 / 255, green: 250 / 255, blue: 252 / 255)
            }
        }
        .ignoresSafeArea()
    }
}

#Preview {
    MainShellView()
        .environment(AuthSessionController())
        .environment(AppThemeController())
        .frame(width: 1100, height: 720)
}

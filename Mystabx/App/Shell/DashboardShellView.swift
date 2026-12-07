//
//  DashboardShellView.swift
//  mystabx
//
//  Post-login Fincept-style home: dual-layer top bar (utility + module tabs),
//  ticker / workspace / widget grid for DASHBOARD; other modules placeholder.
//

import SwiftUI

struct DashboardShellView: View {
    @Environment(AuthSessionController.self) private var session
    @Environment(AppThemeController.self) private var theme

    @State private var module: DashboardModule = .dashboard
    @State private var workspaceTab: String = "Dashboard"
    @State private var searchText: String = ""
    @State private var showCommandPalette = false
    @State private var showChatPlaceholder = false

    private var palette: TerminalPalette { TerminalPalette(isDark: theme.mode == .dark) }
    private let workspaceTabs = ["Dashboard", "默认台", "夜盘盯盘"]
    private let menuTitles = ["File", "Navigate", "View", "Help"]

    var body: some View {
        VStack(spacing: 0) {
            utilityToolbar
            moduleNavBar
            if module == .dashboard {
                tickerStrip
                workspaceStrip
            }
            mainBoard
            statusBar
        }
        .background(palette.canvas)
        .preferredColorScheme(theme.mode.colorScheme)
        .sheet(isPresented: $showCommandPalette) {
            commandPaletteSheet
        }
        .alert("CHAT", isPresented: $showChatPlaceholder) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("聊天面板占位；后续接入 AI Chat。")
        }
    }

    // MARK: - Layer 1: utility toolbar

    private var utilityToolbar: some View {
        HStack(spacing: 8) {
            menuCluster

            searchField

            brandCluster

            liveLamp

            Text("Drag any symbol here to pin")
                .font(.system(size: 10, design: .default).italic())
                .foregroundStyle(palette.mutedText)
                .lineLimit(1)
                .layoutPriority(-1)

            Spacer(minLength: 8)

            TimelineView(.periodic(from: .now, by: 1)) { context in
                Text(clockString(context.date))
                    .font(.system(size: 11, weight: .medium, design: .monospaced))
                    .foregroundStyle(palette.primaryText)
            }

            Text("ENTERPRISE")
                .font(.system(size: 10, weight: .semibold, design: .monospaced))
                .foregroundStyle(palette.primaryText)

            Text("ENTERPRISE")
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .foregroundStyle(Color.black)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(palette.accent)
                .clipShape(RoundedRectangle(cornerRadius: 3))

            Button {
                showChatPlaceholder = true
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "circle.fill")
                        .font(.system(size: 6))
                    Text("CHAT")
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                }
                .foregroundStyle(palette.accent)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .overlay(
                    RoundedRectangle(cornerRadius: 3)
                        .stroke(palette.accent, lineWidth: 1)
                )
            }
            .buttonStyle(.plain)

            Button {
                session.logout()
            } label: {
                Text("LOGOUT")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundStyle(palette.up)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .overlay(
                        RoundedRectangle(cornerRadius: 3)
                            .stroke(palette.up.opacity(0.85), lineWidth: 1)
                    )
            }
            .buttonStyle(.plain)
        }
        .padding(.leading, 78) // clear traffic lights
        .padding(.trailing, 12)
        .padding(.top, 8)
        .padding(.bottom, 6)
        .frame(minHeight: 36)
        .background(palette.panel)
        .overlay(alignment: .bottom) {
            Rectangle().fill(palette.border).frame(height: 1)
        }
    }

    private var menuCluster: some View {
        HStack(spacing: 10) {
            ForEach(menuTitles, id: \.self) { title in
                Menu {
                    switch title {
                    case "File":
                        Button("New Window") {}
                        Button("Save Layout") {}
                        Divider()
                        Button("Refresh All") {}
                    case "Navigate":
                        ForEach(DashboardModule.allCases) { item in
                            Button(item.rawValue) { module = item }
                        }
                    case "View":
                        Button(theme.mode.toggleHelp) {
                            withAnimation(.easeInOut(duration: 0.2)) { theme.toggle() }
                        }
                        Button("Toggle Full Screen") {}
                    default:
                        Button("Documentation") {}
                        Button("About mystabx") {}
                    }
                } label: {
                    Text(title)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(palette.secondaryText)
                }
                .menuStyle(.borderlessButton)
                .fixedSize()
            }
        }
    }

    private var searchField: some View {
        Button {
            showCommandPalette = true
        } label: {
            HStack(spacing: 6) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(palette.mutedText)
                Text("Search symbol…")
                    .font(.system(size: 11))
                    .foregroundStyle(palette.mutedText)
                Spacer(minLength: 4)
                Text("⌘K")
                    .font(.system(size: 10, weight: .semibold, design: .monospaced))
                    .foregroundStyle(palette.mutedText)
                    .padding(.horizontal, 5)
                    .padding(.vertical, 2)
                    .background(palette.panelElevated)
                    .clipShape(RoundedRectangle(cornerRadius: 3))
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .frame(width: 168)
            .background(palette.panelElevated)
            .overlay(
                RoundedRectangle(cornerRadius: 4)
                    .stroke(palette.border, lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 4))
        }
        .buttonStyle(.plain)
        .keyboardShortcut("k", modifiers: .command)
    }

    private var brandCluster: some View {
        HStack(spacing: 6) {
            toolbarDivider
            Text("mystabx")
                .font(.system(size: 12, weight: .bold, design: .monospaced))
                .foregroundStyle(palette.accent)
            Text("TERMINAL")
                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                .foregroundStyle(palette.primaryText)
            toolbarDivider
            Text("PROFESSIONAL RESEARCH DESK")
                .font(.system(size: 9, weight: .medium, design: .monospaced))
                .foregroundStyle(palette.secondaryText)
                .lineLimit(1)
            toolbarDivider
        }
    }

    private var liveLamp: some View {
        HStack(spacing: 5) {
            Circle().fill(palette.live).frame(width: 7, height: 7)
            Text("LIVE")
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .foregroundStyle(palette.live)
        }
    }

    private var toolbarDivider: some View {
        Text("|")
            .font(.system(size: 11, weight: .light, design: .monospaced))
            .foregroundStyle(palette.border)
    }

    // MARK: - Layer 2: module navigation

    private var moduleNavBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 2) {
                ForEach(DashboardModule.allCases) { item in
                    moduleTab(item)
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
        }
        .background(palette.panelElevated)
        .overlay(alignment: .bottom) {
            Rectangle().fill(palette.border).frame(height: 1)
        }
    }

    private func moduleTab(_ item: DashboardModule) -> some View {
        let selected = module == item
        return Button {
            module = item
        } label: {
            Text(item.rawValue)
                .font(.system(size: 11, weight: .bold, design: .monospaced))
                .foregroundStyle(selected ? Color.black : palette.secondaryText)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(selected ? palette.accent : Color.clear)
                .clipShape(RoundedRectangle(cornerRadius: 3))
        }
        .buttonStyle(.plain)
    }

    private func clockString(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        formatter.dateFormat = "dd MMM yy HH:mm:ss"
        return formatter.string(from: date).uppercased()
    }

    private var commandPaletteSheet: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Command")
                .font(.headline)
            TextField("Search symbol or screen…", text: $searchText)
                .textFieldStyle(.roundedBorder)
                .onSubmit {
                    jumpFromSearch()
                }
            List(DashboardModule.allCases) { item in
                Button(item.rawValue) {
                    module = item
                    showCommandPalette = false
                    searchText = ""
                }
            }
            HStack {
                Spacer()
                Button("Close") {
                    showCommandPalette = false
                }
                .keyboardShortcut(.cancelAction)
            }
        }
        .padding(16)
        .frame(width: 420, height: 360)
    }

    private func jumpFromSearch() {
        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        if let match = DashboardModule.allCases.first(where: { $0.rawValue.contains(q) || $0.id.contains(q) }) {
            module = match
        }
        showCommandPalette = false
        searchText = ""
    }

    // MARK: - Ticker

    private var tickerStrip: some View {
        TimelineView(.animation(minimumInterval: 1 / 30)) { context in
            let offset = tickerOffset(at: context.date)
            HStack(spacing: 0) {
                tickerContent
                    .offset(x: offset)
                tickerContent
                    .offset(x: offset)
            }
        }
        .frame(height: 28)
        .clipped()
        .background(palette.panelElevated)
        .overlay(alignment: .bottom) {
            Rectangle().fill(palette.hairline).frame(height: 1)
        }
        .overlay(alignment: .leading) {
            LinearGradient(
                colors: [palette.panelElevated, palette.panelElevated.opacity(0)],
                startPoint: .leading,
                endPoint: .trailing
            )
            .frame(width: 24)
        }
        .overlay(alignment: .trailing) {
            LinearGradient(
                colors: [palette.panelElevated.opacity(0), palette.panelElevated],
                startPoint: .leading,
                endPoint: .trailing
            )
            .frame(width: 24)
        }
    }

    private var tickerContent: some View {
        HStack(spacing: 22) {
            ForEach(DashboardDemoData.ticker) { tick in
                HStack(spacing: 8) {
                    Text(tick.symbol)
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundStyle(palette.primaryText)
                    Text(DashboardDemoData.price(tick.last))
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundStyle(palette.secondaryText)
                    Text(DashboardDemoData.pct(tick.changePct))
                        .font(.system(size: 11, weight: .semibold, design: .monospaced))
                        .foregroundStyle(palette.change(tick.changePct))
                }
            }
        }
        .padding(.horizontal, 16)
    }

    private func tickerOffset(at date: Date) -> CGFloat {
        let cycle: Double = 48
        let progress = date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: cycle) / cycle
        return -CGFloat(progress) * 1400
    }

    // MARK: - Workspace tabs

    private var workspaceStrip: some View {
        HStack(spacing: 0) {
            ForEach(workspaceTabs, id: \.self) { tab in
                let selected = workspaceTab == tab
                Button {
                    workspaceTab = tab
                } label: {
                    Text(tab)
                        .font(.system(size: 11, weight: selected ? .semibold : .medium))
                        .foregroundStyle(selected ? palette.primaryText : palette.secondaryText)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(selected ? palette.canvas : Color.clear)
                        .overlay(alignment: .bottom) {
                            Rectangle()
                                .fill(selected ? palette.accent : Color.clear)
                                .frame(height: 2)
                        }
                }
                .buttonStyle(.plain)
            }
            Spacer()
            Text("演示数据 · 未接 CTP")
                .font(.system(size: 10))
                .foregroundStyle(palette.mutedText)
                .padding(.trailing, 12)
        }
        .background(palette.panel)
        .overlay(alignment: .bottom) {
            Rectangle().fill(palette.border).frame(height: 1)
        }
    }

    // MARK: - Main board

    private var mainBoard: some View {
        HStack(spacing: 0) {
            ScrollView {
                Group {
                    if module == .dashboard {
                        widgetGrid
                    } else {
                        placeholderModule
                    }
                }
                .padding(10)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            if module == .dashboard {
                MarketPulseRail(palette: palette)
                    .frame(width: 248)
            }
        }
    }

    private var widgetGrid: some View {
        VStack(spacing: 10) {
            HStack(alignment: .top, spacing: 10) {
                IndexBoardTile(palette: palette)
                    .frame(minHeight: 220)
                SectorHeatmapTile(palette: palette)
                    .frame(minHeight: 220)
                RiskOnOffTile(palette: palette)
                    .frame(minHeight: 220)
            }
            .frame(maxWidth: .infinity)

            HStack(alignment: .top, spacing: 10) {
                MoversTile(palette: palette)
                    .frame(minHeight: 210)
                NewsTile(palette: palette)
                    .frame(minHeight: 210)
            }
            .frame(maxWidth: .infinity)

            HStack(alignment: .top, spacing: 10) {
                EconomicCalendarTile(palette: palette)
                    .frame(minHeight: 200)
                FXCommoditiesTile(palette: palette)
                    .frame(minHeight: 200)
                DeskNoteTile(palette: palette)
                    .frame(minHeight: 200)
            }
            .frame(maxWidth: .infinity)
        }
    }

    private var placeholderModule: some View {
        VStack(spacing: 10) {
            Image(systemName: "square.grid.2x2")
                .font(.system(size: 28, weight: .light))
                .foregroundStyle(palette.mutedText)
            Text("\(module.placeholderTitle) 工作区")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(palette.primaryText)
            Text("模块导航已切换；业务页后续接入。当前首页以 DASHBOARD 演示台为准。")
                .font(.system(size: 12))
                .foregroundStyle(palette.secondaryText)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, minHeight: 360)
        .padding(24)
        .background(palette.panel)
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(palette.border, lineWidth: 1))
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }

    // MARK: - Status bar

    private var statusBar: some View {
        HStack(spacing: 14) {
            statusChip(dot: palette.live, text: "ONLINE")
            Text("DEMO FEED")
                .foregroundStyle(palette.secondaryText)
            Text("tab · \(module.rawValue)")
                .foregroundStyle(palette.mutedText)
            Spacer()
            Text("mem 182 MB")
                .foregroundStyle(palette.mutedText)
            Text("lat 12 ms")
                .foregroundStyle(palette.secondaryText)
            statusChip(dot: palette.live, text: "READY")
            Text("mystabx · macOS")
                .foregroundStyle(palette.mutedText)
        }
        .font(.system(size: 10, weight: .medium, design: .monospaced))
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(palette.panel)
        .overlay(alignment: .top) {
            Rectangle().fill(palette.border).frame(height: 1)
        }
    }

    private func statusChip(dot: Color, text: String) -> some View {
        HStack(spacing: 5) {
            Circle().fill(dot).frame(width: 6, height: 6)
            Text(text)
                .foregroundStyle(palette.primaryText)
        }
    }
}

#Preview {
    DashboardShellView()
        .environment(AuthSessionController())
        .environment(AppThemeController())
        .frame(width: 1280, height: 800)
}

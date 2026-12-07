//
//  DashboardShellView.swift
//  mystabx
//
//  Post-login Fincept-style home: dual-layer top bar (utility + module tabs),
//  workspace / widget grid for 工作台; other modules placeholder.
//

import SwiftUI

struct DashboardShellView: View {
    @Environment(AuthSessionController.self) private var session
    @Environment(AppThemeController.self) private var theme

    @State private var module: DashboardModule = .dashboard
    @State private var workspaceTab: String = "工作台"
    @State private var searchText: String = ""
    @State private var showCommandPalette = false
    @State private var showChatPlaceholder = false
    /// Fincept PULSE session toggle — hide rail to give the grid full width.
    @State private var showMarketPulse = true
    @State private var compactTiles = false

    private var palette: TerminalPalette { TerminalPalette(isDark: theme.mode == .dark) }
    private let workspaceTabs = ["工作台", "默认台", "夜盘盯盘"]
    private let menuTitles = ["文件", "导航", "视图", "帮助"]
    private let marketPulseWidth: CGFloat = 268

    var body: some View {
        VStack(spacing: 0) {
            utilityToolbar
            moduleNavBar
            if module == .dashboard {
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
        .alert("聊天", isPresented: $showChatPlaceholder) {
            Button("好", role: .cancel) {}
        } message: {
            Text("聊天面板占位；后续接入 AI 对话。")
        }
    }

    // MARK: - Layer 1: utility toolbar

    private var utilityToolbar: some View {
        HStack(spacing: 8) {
            menuCluster

            searchField

            brandCluster

            liveLamp

            Text("拖入合约代码以固定")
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
                    Text("聊天")
                        .font(.system(size: 10, weight: .bold, design: .default))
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
            .contentShape(Rectangle())

            Button {
                session.logout()
            } label: {
                Text("退出")
                    .font(.system(size: 10, weight: .bold, design: .default))
                    .foregroundStyle(palette.up)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .overlay(
                        RoundedRectangle(cornerRadius: 3)
                            .stroke(palette.up.opacity(0.85), lineWidth: 1)
                    )
            }
            .buttonStyle(.plain)
            .contentShape(Rectangle())
        }
        .padding(.leading, 78) // clear traffic lights
        .padding(.trailing, 12)
        .padding(.top, 6)
        .padding(.bottom, 6)
        .frame(height: 40)
        .background(palette.panel)
        .contentShape(Rectangle())
        .clipped()
        .overlay(alignment: .bottom) {
            Rectangle().fill(palette.border).frame(height: 1)
        }
    }

    private var menuCluster: some View {
        HStack(spacing: 4) {
            ForEach(menuTitles, id: \.self) { title in
                Menu {
                    switch title {
                    case "文件":
                        Button("新建窗口") {}
                        Button("保存布局") {}
                        Divider()
                        Button("全部刷新") {}
                    case "导航":
                        ForEach(DashboardModule.allCases) { item in
                            Button(item.title) { module = item }
                        }
                    case "视图":
                        Button(theme.mode.toggleHelp) {
                            withAnimation(.easeInOut(duration: 0.2)) { theme.toggle() }
                        }
                        Button("切换全屏") {}
                    default:
                        Button("文档") {}
                        Button("关于 mystabx") {}
                    }
                } label: {
                    Text(title)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(palette.secondaryText)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 8)
                        .frame(minHeight: 28)
                        .contentShape(Rectangle())
                }
                .menuStyle(.borderlessButton)
                .fixedSize()
                .contentShape(Rectangle())
            }
        }
        .frame(height: 28)
        .contentShape(Rectangle())
    }

    private var searchField: some View {
        Button {
            showCommandPalette = true
        } label: {
            HStack(spacing: 6) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(palette.mutedText)
                Text("搜索合约…")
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
            Text("专业研究台")
                .font(.system(size: 9, weight: .medium, design: .default))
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
            HStack(spacing: 4) {
                ForEach(DashboardModule.allCases) { item in
                    moduleTab(item)
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .frame(minHeight: 36)
        }
        .frame(height: 40)
        .background(palette.panelElevated)
        .contentShape(Rectangle())
        .clipped()
        .overlay(alignment: .bottom) {
            Rectangle().fill(palette.border).frame(height: 1)
        }
    }

    private func moduleTab(_ item: DashboardModule) -> some View {
        let selected = module == item
        return Button {
            module = item
        } label: {
            Text(item.title)
                .font(.system(size: 11, weight: .semibold, design: .default))
                .foregroundStyle(selected ? Color.black : palette.secondaryText)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .frame(minHeight: 28)
                .background(selected ? palette.accent : Color.clear)
                .clipShape(RoundedRectangle(cornerRadius: 3))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .contentShape(Rectangle())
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
            Text("命令")
                .font(.headline)
            TextField("搜索合约或页面…", text: $searchText)
                .textFieldStyle(.roundedBorder)
                .onSubmit {
                    jumpFromSearch()
                }
            List(DashboardModule.allCases) { item in
                Button(item.title) {
                    module = item
                    showCommandPalette = false
                    searchText = ""
                }
            }
            HStack {
                Spacer()
                Button("关闭") {
                    showCommandPalette = false
                }
                .keyboardShortcut(.cancelAction)
            }
        }
        .padding(16)
        .frame(width: 420, height: 360)
    }

    private func jumpFromSearch() {
        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        let upper = q.uppercased()
        if let match = DashboardModule.allCases.first(where: {
            $0.title.localizedCaseInsensitiveContains(q)
                || $0.id.localizedCaseInsensitiveContains(upper)
                || $0.rawValue.localizedCaseInsensitiveContains(upper)
        }) {
            module = match
        }
        showCommandPalette = false
        searchText = ""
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
                .contentShape(Rectangle())
            }
            Spacer(minLength: 8)
            workspaceChip(title: "COMPACT", active: compactTiles) {
                compactTiles.toggle()
            }
            workspaceChip(title: "PULSE", active: showMarketPulse) {
                showMarketPulse.toggle()
            }
            Text("演示 · 未接 CTP")
                .font(.system(size: 10))
                .foregroundStyle(palette.mutedText)
                .padding(.leading, 8)
                .padding(.trailing, 12)
        }
        .background(palette.panel)
        .overlay(alignment: .bottom) {
            Rectangle().fill(palette.border).frame(height: 1)
        }
    }

    private func workspaceChip(title: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .foregroundStyle(active ? Color.black : palette.secondaryText)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(active ? palette.accent : Color.clear)
                .overlay(
                    RoundedRectangle(cornerRadius: 3)
                        .stroke(active ? palette.accent : palette.border, lineWidth: 1)
                )
                .clipShape(RoundedRectangle(cornerRadius: 3))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .padding(.trailing, 6)
    }

    // MARK: - Main board

    private var mainBoard: some View {
        GeometryReader { geo in
            let pulseVisible = module == .dashboard && showMarketPulse && geo.size.width >= 980
            let gap: CGFloat = 0
            HStack(spacing: gap) {
                Group {
                    if module == .dashboard {
                        adaptiveWidgetBoard(availableWidth: pulseVisible ? geo.size.width - marketPulseWidth : geo.size.width)
                    } else {
                        ScrollView {
                            placeholderModule
                                .padding(10)
                        }
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                if pulseVisible {
                    MarketPulseRail(palette: palette, compact: compactTiles)
                        .frame(width: marketPulseWidth)
                        .frame(maxHeight: .infinity)
                }
            }
        }
    }

    /// Fincept-style 3×3 board: scales row heights with the window; reflows when narrow.
    private func adaptiveWidgetBoard(availableWidth: CGFloat) -> some View {
        GeometryReader { geo in
            let inset: CGFloat = compactTiles ? 6 : 10
            let gap: CGFloat = compactTiles ? 6 : 10
            let width = max(0, min(availableWidth, geo.size.width) - inset * 2)
            let height = max(0, geo.size.height - inset * 2)
            let columns = widgetColumnCount(for: width)
            let tileCount = 9

            Group {
                if columns == 1 {
                    ScrollView {
                        VStack(spacing: gap) {
                            ForEach(0..<tileCount, id: \.self) { index in
                                widgetCell(index)
                                    .frame(maxWidth: .infinity)
                                    .frame(minHeight: compactTiles ? 150 : 180)
                            }
                        }
                        .padding(inset)
                        .frame(maxWidth: .infinity)
                    }
                } else if columns == 2 {
                    let rows = 5 // 2+2+2+2+1
                    let rowHeight = max(110, (height - gap * CGFloat(rows - 1)) / CGFloat(rows))
                    VStack(spacing: gap) {
                        widgetRow([0, 1], gap: gap, height: rowHeight)
                        widgetRow([2, 3], gap: gap, height: rowHeight)
                        widgetRow([4, 5], gap: gap, height: rowHeight)
                        widgetRow([6, 7], gap: gap, height: rowHeight)
                        widgetRow([8], gap: gap, height: rowHeight)
                    }
                    .padding(inset)
                    .frame(width: geo.size.width, height: geo.size.height, alignment: .topLeading)
                } else {
                    // Wide Fincept 3×3 — top row slightly taller.
                    let top = max(130, height * 0.36)
                    let mid = max(120, height * 0.32)
                    let bottom = max(120, height - top - mid - gap * 2)
                    VStack(spacing: gap) {
                        widgetRow([0, 1, 2], gap: gap, height: top)
                        widgetRow([3, 4, 5], gap: gap, height: mid)
                        widgetRow([6, 7, 8], gap: gap, height: bottom)
                    }
                    .padding(inset)
                    .frame(width: geo.size.width, height: geo.size.height, alignment: .topLeading)
                }
            }
        }
    }

    private func widgetColumnCount(for width: CGFloat) -> Int {
        if width >= 900 { return 3 }
        if width >= 620 { return 2 }
        return 1
    }

    private func widgetRow(_ indices: [Int], gap: CGFloat, height: CGFloat) -> some View {
        HStack(alignment: .top, spacing: gap) {
            ForEach(indices, id: \.self) { index in
                widgetCell(index)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: height)
    }

    @ViewBuilder
    private func widgetCell(_ index: Int) -> some View {
        switch index {
        case 0: IndexBoardTile(palette: palette)
        case 1: SectorHeatmapTile(palette: palette)
        case 2: RiskOnOffTile(palette: palette)
        case 3: MoversTile(palette: palette)
        case 4: NewsTile(palette: palette)
        case 5: EconomicCalendarTile(palette: palette)
        case 6: FXTile(palette: palette)
        case 7: CommoditiesTile(palette: palette)
        default: DeskNoteTile(palette: palette)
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
            Text("模块导航已切换；业务页后续接入。当前首页以「工作台」演示台为准。")
                .font(.system(size: 12))
                .foregroundStyle(palette.secondaryText)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, minHeight: 360, maxHeight: .infinity)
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
            Text("tab · \(module.title)")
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

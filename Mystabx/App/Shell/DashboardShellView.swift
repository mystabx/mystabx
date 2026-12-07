//
//  DashboardShellView.swift
//  mystabx
//
//  Post-login Fincept-style home: top modules, ticker, workspace,
//  widget grid, Market Pulse rail, status bar. Demo data only.
//

import SwiftUI

struct DashboardShellView: View {
    @Environment(AuthSessionController.self) private var session
    @Environment(AppThemeController.self) private var theme

    @State private var module: DashboardModule = .workbench
    @State private var workspaceTab: String = "Dashboard"

    private var palette: TerminalPalette { TerminalPalette(isDark: theme.mode == .dark) }
    private let workspaceTabs = ["Dashboard", "默认台", "夜盘盯盘"]

    var body: some View {
        VStack(spacing: 0) {
            topBar
            tickerStrip
            workspaceStrip
            mainBoard
            statusBar
        }
        .background(palette.canvas)
        .preferredColorScheme(theme.mode.colorScheme)
    }

    // MARK: - Top bar

    private var topBar: some View {
        HStack(spacing: 12) {
            Image(theme.mode == .dark ? "WordmarkLight" : "WordmarkDark")
                .resizable()
                .scaledToFit()
                .frame(height: 16)
                .frame(maxWidth: 110, alignment: .leading)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 4) {
                    ForEach(DashboardModule.allCases) { item in
                        moduleButton(item)
                    }
                }
            }

            Spacer(minLength: 8)

            HStack(spacing: 10) {
                HStack(spacing: 5) {
                    Circle().fill(palette.live).frame(width: 7, height: 7)
                    Text("LIVE")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(palette.live)
                }

                TimelineView(.periodic(from: .now, by: 1)) { context in
                    Text(clockString(context.date))
                        .font(.system(size: 11, weight: .medium, design: .monospaced))
                        .foregroundStyle(palette.secondaryText)
                }

                Text(session.session?.user.username ?? "—")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(palette.primaryText)

                Button {
                    withAnimation(.easeInOut(duration: 0.2)) { theme.toggle() }
                } label: {
                    Image(systemName: theme.mode.toggleSystemImage)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(palette.secondaryText)
                        .frame(width: 26, height: 26)
                        .background(palette.panelElevated)
                        .overlay(RoundedRectangle(cornerRadius: 5).stroke(palette.border, lineWidth: 1))
                        .clipShape(RoundedRectangle(cornerRadius: 5))
                }
                .buttonStyle(.plain)
                .help(theme.mode.toggleHelp)

                Button("退出") {
                    session.logout()
                }
                .buttonStyle(.plain)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(palette.primaryText)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(palette.panelElevated)
                .overlay(RoundedRectangle(cornerRadius: 5).stroke(palette.border, lineWidth: 1))
                .clipShape(RoundedRectangle(cornerRadius: 5))
            }
        }
        .padding(.leading, 78) // clear traffic lights
        .padding(.trailing, 14)
        .padding(.top, 10)
        .padding(.bottom, 8)
        .background(palette.panel)
        .overlay(alignment: .bottom) {
            Rectangle().fill(palette.border).frame(height: 1)
        }
    }

    private func moduleButton(_ item: DashboardModule) -> some View {
        let selected = module == item
        return Button {
            module = item
        } label: {
            Text(item.rawValue)
                .font(.system(size: 12, weight: selected ? .semibold : .medium))
                .foregroundStyle(selected ? palette.primaryText : palette.secondaryText)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(selected ? palette.accentSoft : Color.clear)
                .overlay(
                    RoundedRectangle(cornerRadius: 5)
                        .stroke(selected ? palette.accent.opacity(0.45) : Color.clear, lineWidth: 1)
                )
                .clipShape(RoundedRectangle(cornerRadius: 5))
        }
        .buttonStyle(.plain)
    }

    private func clockString(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        formatter.dateFormat = "dd MMM HH:mm:ss'Z'"
        return formatter.string(from: date).uppercased()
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
        // Approximate half-width of duplicated strip; visual marquee.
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
            Text(module == .workbench ? "演示数据 · 未接 CTP" : "\(module.rawValue) · 占位")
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
                    if module == .workbench {
                        widgetGrid
                    } else {
                        placeholderModule
                    }
                }
                .padding(10)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            MarketPulseRail(palette: palette)
                .frame(width: 248)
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
            Text("\(module.rawValue) 工作区")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(palette.primaryText)
            Text("顶栏模块可切换；业务页后续接入。当前首页以工作台 Dashboard 为准。")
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
            Text("layout · Dashboard")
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

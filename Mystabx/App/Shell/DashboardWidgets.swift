//
//  DashboardWidgets.swift
//  mystabx
//
//  Dashboard grid tiles + Market Pulse rail (demo data).
//

import SwiftUI

// MARK: - Tile chrome

struct DashboardTile<Content: View>: View {
    let title: String
    var subtitle: String? = nil
    let palette: TerminalPalette
    @ViewBuilder var content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                Text(title.uppercased())
                    .font(.system(size: 10, weight: .bold, design: .default))
                    .tracking(0.8)
                    .foregroundStyle(palette.secondaryText)
                if let subtitle {
                    Text(subtitle)
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(palette.mutedText)
                }
                Spacer(minLength: 0)
                Circle()
                    .fill(palette.live.opacity(0.85))
                    .frame(width: 5, height: 5)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(palette.panelElevated)
            .overlay(alignment: .bottom) {
                Rectangle().fill(palette.hairline).frame(height: 1)
            }

            ScrollView {
                content()
                    .frame(maxWidth: .infinity, alignment: .topLeading)
                    .padding(10)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .background(palette.panel)
        .overlay(
            RoundedRectangle(cornerRadius: 6)
                .stroke(palette.border, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 6))
    }
}

// MARK: - Index board

struct IndexBoardTile: View {
    let palette: TerminalPalette
    private let rows = DashboardDemoData.indices

    var body: some View {
        DashboardTile(title: "指数表", subtitle: "股指 · 主力", palette: palette) {
            VStack(spacing: 0) {
                header
                ForEach(rows) { row in
                    HStack(spacing: 8) {
                        Text(row.symbol)
                            .font(.system(size: 11, weight: .semibold, design: .monospaced))
                            .foregroundStyle(palette.primaryText)
                            .frame(width: 62, alignment: .leading)
                        Text(row.name)
                            .font(.system(size: 11))
                            .foregroundStyle(palette.secondaryText)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        Text(DashboardDemoData.price(row.last))
                            .font(.system(size: 11, weight: .medium, design: .monospaced))
                            .foregroundStyle(palette.primaryText)
                        Text(DashboardDemoData.pct(row.changePct))
                            .font(.system(size: 11, weight: .semibold, design: .monospaced))
                            .foregroundStyle(palette.change(row.changePct))
                            .frame(width: 58, alignment: .trailing)
                    }
                    .padding(.vertical, 4)
                    Divider().overlay(palette.hairline)
                }
            }
        }
    }

    private var header: some View {
        HStack {
            Text("合约").frame(width: 62, alignment: .leading)
            Text("名称").frame(maxWidth: .infinity, alignment: .leading)
            Text("最新")
            Text("涨跌").frame(width: 58, alignment: .trailing)
        }
        .font(.system(size: 10, weight: .medium))
        .foregroundStyle(palette.mutedText)
        .padding(.bottom, 4)
    }
}

// MARK: - Sector heatmap

struct SectorHeatmapTile: View {
    let palette: TerminalPalette
    private let cells = DashboardDemoData.sectors

    private let columns = [
        GridItem(.flexible(), spacing: 4),
        GridItem(.flexible(), spacing: 4),
        GridItem(.flexible(), spacing: 4),
        GridItem(.flexible(), spacing: 4),
    ]

    var body: some View {
        DashboardTile(title: "板块热力", subtitle: "商品板块 · 1D", palette: palette) {
            LazyVGrid(columns: columns, spacing: 4) {
                ForEach(cells) { cell in
                    VStack(spacing: 4) {
                        Text(cell.name)
                            .font(.system(size: 11, weight: .semibold))
                        Text(DashboardDemoData.pct(cell.changePct))
                            .font(.system(size: 10, weight: .medium, design: .monospaced))
                    }
                    .foregroundStyle(heatText(cell.changePct))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(heatFill(cell.changePct))
                    .clipShape(RoundedRectangle(cornerRadius: 4))
                }
            }
        }
    }

    private func heatFill(_ pct: Double) -> Color {
        let intensity = min(abs(pct) / 1.6, 1)
        if pct >= 0 {
            return palette.up.opacity(0.18 + 0.55 * intensity)
        }
        return palette.down.opacity(0.18 + 0.55 * intensity)
    }

    private func heatText(_ pct: Double) -> Color {
        abs(pct) > 0.9 ? Color.white : palette.primaryText
    }
}

// MARK: - Risk On/Off

struct RiskOnOffTile: View {
    let palette: TerminalPalette
    private let score = DashboardDemoData.riskScore

    var body: some View {
        DashboardTile(title: "风险偏好", subtitle: "Risk On / Off", palette: palette) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(String(format: "%.0f", score))
                        .font(.system(size: 36, weight: .bold, design: .rounded))
                        .foregroundStyle(palette.up)
                    Text("/ 100")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(palette.mutedText)
                    Spacer()
                    Text(DashboardDemoData.riskLabel)
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(palette.up)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(palette.up.opacity(0.15))
                        .clipShape(Capsule())
                }

                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(palette.border.opacity(0.5))
                        Capsule()
                            .fill(
                                LinearGradient(
                                    colors: [palette.down, palette.accent, palette.up],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .frame(width: geo.size.width * score / 100)
                    }
                }
                .frame(height: 8)

                HStack {
                    metric("VIX 代理", String(format: "%.1f", DashboardDemoData.vixProxy))
                    Spacer()
                    metric("上涨家数", "\(DashboardDemoData.advancing)")
                    Spacer()
                    metric("下跌家数", "\(DashboardDemoData.declining)")
                }
            }
        }
    }

    private func metric(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(.system(size: 10))
                .foregroundStyle(palette.mutedText)
            Text(value)
                .font(.system(size: 13, weight: .semibold, design: .monospaced))
                .foregroundStyle(palette.primaryText)
        }
    }
}

// MARK: - Movers

struct MoversTile: View {
    let palette: TerminalPalette

    var body: some View {
        DashboardTile(title: "涨跌榜", subtitle: "Gainers · Losers", palette: palette) {
            HStack(alignment: .top, spacing: 12) {
                moverColumn(title: "涨幅", rows: DashboardDemoData.gainers)
                Rectangle().fill(palette.hairline).frame(width: 1)
                moverColumn(title: "跌幅", rows: DashboardDemoData.losers)
            }
        }
    }

    private func moverColumn(title: String, rows: [MoverRow]) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(palette.secondaryText)
            ForEach(rows) { row in
                HStack {
                    VStack(alignment: .leading, spacing: 1) {
                        Text(row.symbol)
                            .font(.system(size: 11, weight: .semibold, design: .monospaced))
                            .foregroundStyle(palette.primaryText)
                        Text(row.volume)
                            .font(.system(size: 9))
                            .foregroundStyle(palette.mutedText)
                    }
                    Spacer()
                    Text(DashboardDemoData.pct(row.changePct))
                        .font(.system(size: 11, weight: .semibold, design: .monospaced))
                        .foregroundStyle(palette.change(row.changePct))
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - News

struct NewsTile: View {
    let palette: TerminalPalette

    var body: some View {
        DashboardTile(title: "新闻", subtitle: "Desk Wire", palette: palette) {
            VStack(alignment: .leading, spacing: 8) {
                ForEach(DashboardDemoData.news) { item in
                    HStack(alignment: .top, spacing: 8) {
                        Text(item.time)
                            .font(.system(size: 10, design: .monospaced))
                            .foregroundStyle(palette.mutedText)
                            .frame(width: 36, alignment: .leading)
                        VStack(alignment: .leading, spacing: 2) {
                            HStack(spacing: 6) {
                                Text(item.source)
                                    .font(.system(size: 10, weight: .semibold))
                                    .foregroundStyle(palette.accent)
                                Text(item.impact)
                                    .font(.system(size: 9, weight: .bold))
                                    .foregroundStyle(impactColor(item.impact))
                                    .padding(.horizontal, 5)
                                    .padding(.vertical, 1)
                                    .background(impactColor(item.impact).opacity(0.14))
                                    .clipShape(RoundedRectangle(cornerRadius: 3))
                            }
                            Text(item.headline)
                                .font(.system(size: 11))
                                .foregroundStyle(palette.primaryText)
                                .lineLimit(2)
                        }
                    }
                }
            }
        }
    }

    private func impactColor(_ impact: String) -> Color {
        switch impact {
        case "高": return palette.up
        case "中": return Color.orange
        default: return palette.secondaryText
        }
    }
}

// MARK: - Economic calendar

struct EconomicCalendarTile: View {
    let palette: TerminalPalette

    var body: some View {
        DashboardTile(title: "经济日历", subtitle: "Macro", palette: palette) {
            VStack(spacing: 0) {
                ForEach(DashboardDemoData.calendar) { event in
                    HStack(alignment: .top, spacing: 8) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(event.time)
                                .font(.system(size: 10, design: .monospaced))
                                .foregroundStyle(palette.mutedText)
                            Text(event.region)
                                .font(.system(size: 9, weight: .bold))
                                .foregroundStyle(palette.accent)
                        }
                        .frame(width: 40, alignment: .leading)

                        VStack(alignment: .leading, spacing: 2) {
                            HStack(spacing: 3) {
                                ForEach(0..<3, id: \.self) { i in
                                    Circle()
                                        .fill(i < event.importance ? palette.up : palette.border)
                                        .frame(width: 5, height: 5)
                                }
                            }
                            Text(event.title)
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(palette.primaryText)
                        }
                        Spacer(minLength: 0)
                        VStack(alignment: .trailing, spacing: 2) {
                            Text(event.actual)
                                .font(.system(size: 10, weight: .semibold, design: .monospaced))
                                .foregroundStyle(palette.primaryText)
                            Text(event.forecast)
                                .font(.system(size: 9, design: .monospaced))
                                .foregroundStyle(palette.mutedText)
                        }
                    }
                    .padding(.vertical, 5)
                    if event.id != DashboardDemoData.calendar.last?.id {
                        Divider().overlay(palette.hairline)
                    }
                }
            }
        }
    }
}

// MARK: - FX

struct FXTile: View {
    let palette: TerminalPalette

    var body: some View {
        DashboardTile(title: "外汇", subtitle: "FX Majors", palette: palette) {
            quoteList(rows: DashboardDemoData.fx)
        }
    }

    private func quoteList(rows: [FXRow]) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            ForEach(rows) { row in
                HStack {
                    Text(row.pair)
                        .font(.system(size: 11, weight: .medium, design: .monospaced))
                        .foregroundStyle(palette.primaryText)
                    Spacer()
                    Text(DashboardDemoData.price(row.last))
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundStyle(palette.secondaryText)
                    Text(DashboardDemoData.pct(row.changePct))
                        .font(.system(size: 10, weight: .semibold, design: .monospaced))
                        .foregroundStyle(palette.change(row.changePct))
                        .frame(width: 52, alignment: .trailing)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Commodities

struct CommoditiesTile: View {
    let palette: TerminalPalette

    var body: some View {
        DashboardTile(title: "商品", subtitle: "Commodities", palette: palette) {
            VStack(alignment: .leading, spacing: 6) {
                ForEach(DashboardDemoData.commodities) { row in
                    HStack {
                        Text(row.pair)
                            .font(.system(size: 11, weight: .medium, design: .monospaced))
                            .foregroundStyle(palette.primaryText)
                        Spacer()
                        Text(DashboardDemoData.price(row.last))
                            .font(.system(size: 11, design: .monospaced))
                            .foregroundStyle(palette.secondaryText)
                        Text(DashboardDemoData.pct(row.changePct))
                            .font(.system(size: 10, weight: .semibold, design: .monospaced))
                            .foregroundStyle(palette.change(row.changePct))
                            .frame(width: 52, alignment: .trailing)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

// MARK: - Desk Note

struct DeskNoteTile: View {
    let palette: TerminalPalette

    var body: some View {
        DashboardTile(title: "Desk Note", subtitle: "台笔记", palette: palette) {
            Text(DashboardDemoData.deskNote)
                .font(.system(size: 11))
                .foregroundStyle(palette.secondaryText)
                .lineSpacing(3)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
    }
}

// MARK: - Market Pulse rail

struct MarketPulseRail: View {
    let palette: TerminalPalette
    var compact: Bool = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: compact ? 8 : 12) {
                railHeader
                riskBlock
                breadthBlock
                advDecBlock
                globalSnapshotBlock
                marketHoursBlock
            }
            .padding(compact ? 8 : 10)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(palette.panel)
        .overlay(alignment: .leading) {
            Rectangle().fill(palette.border).frame(width: 1)
        }
    }

    private var railHeader: some View {
        HStack {
            Text("市场脉搏")
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(palette.primaryText)
            Text("PULSE")
                .font(.system(size: 9, weight: .bold, design: .monospaced))
                .foregroundStyle(palette.mutedText)
            Spacer()
            HStack(spacing: 4) {
                Circle().fill(palette.live).frame(width: 6, height: 6)
                Text("LIVE")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(palette.live)
            }
        }
    }

    private var riskBlock: some View {
        let score = DashboardDemoData.riskScore
        return VStack(alignment: .leading, spacing: 8) {
            Text("风险偏好")
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(palette.mutedText)
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(String(format: "%.0f", score))
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .foregroundStyle(score >= 50 ? palette.up : palette.down)
                Text("/100")
                    .font(.system(size: 11))
                    .foregroundStyle(palette.mutedText)
                Spacer()
                Text(DashboardDemoData.riskLabel)
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(score >= 50 ? palette.up : palette.down)
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [palette.down, palette.accent, palette.up],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                    Circle()
                        .fill(Color.white)
                        .frame(width: 10, height: 10)
                        .shadow(radius: 1)
                        .offset(x: max(0, geo.size.width * score / 100 - 5))
                }
            }
            .frame(height: 10)
            Text(String(format: "VIX 代理 %.1f · 上涨 %d", DashboardDemoData.vixProxy, DashboardDemoData.advancing))
                .font(.system(size: 10, design: .monospaced))
                .foregroundStyle(palette.secondaryText)
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(palette.panelElevated)
        .overlay(RoundedRectangle(cornerRadius: 6).stroke(palette.border, lineWidth: 1))
        .clipShape(RoundedRectangle(cornerRadius: 6))
    }

    private var breadthBlock: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("市场宽度")
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(palette.mutedText)
            ForEach(DashboardDemoData.breadthBaskets) { basket in
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(basket.name)
                            .font(.system(size: 10, weight: .medium))
                            .foregroundStyle(palette.secondaryText)
                        Spacer()
                        Text("\(basket.advancing)/\(basket.total)")
                            .font(.system(size: 10, design: .monospaced))
                            .foregroundStyle(palette.primaryText)
                    }
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(palette.border.opacity(0.45))
                            Capsule()
                                .fill(palette.up)
                                .frame(width: geo.size.width * Double(basket.advancing) / Double(max(basket.total, 1)))
                        }
                    }
                    .frame(height: 6)
                }
            }
            HStack {
                breadthLabel("\(DashboardDemoData.advancing) 涨", color: palette.up)
                Spacer()
                breadthLabel("\(DashboardDemoData.unchanged) 平", color: palette.secondaryText)
                Spacer()
                breadthLabel("\(DashboardDemoData.declining) 跌", color: palette.down)
            }
        }
        .padding(10)
        .background(palette.panelElevated)
        .overlay(RoundedRectangle(cornerRadius: 6).stroke(palette.border, lineWidth: 1))
        .clipShape(RoundedRectangle(cornerRadius: 6))
    }

    private func breadthLabel(_ text: String, color: Color) -> some View {
        Text(text)
            .font(.system(size: 10, weight: .semibold))
            .foregroundStyle(color)
    }

    private var advDecBlock: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("涨跌榜")
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(palette.mutedText)
            ForEach(DashboardDemoData.gainers.prefix(4)) { row in
                HStack {
                    Text(row.symbol)
                        .font(.system(size: 10, weight: .semibold, design: .monospaced))
                        .foregroundStyle(palette.primaryText)
                    Text(row.volume)
                        .font(.system(size: 9))
                        .foregroundStyle(palette.mutedText)
                        .lineLimit(1)
                    Spacer()
                    Text(DashboardDemoData.pct(row.changePct))
                        .font(.system(size: 10, weight: .semibold, design: .monospaced))
                        .foregroundStyle(palette.up)
                }
            }
            Divider().overlay(palette.hairline)
            ForEach(DashboardDemoData.losers.prefix(4)) { row in
                HStack {
                    Text(row.symbol)
                        .font(.system(size: 10, weight: .semibold, design: .monospaced))
                        .foregroundStyle(palette.primaryText)
                    Text(row.volume)
                        .font(.system(size: 9))
                        .foregroundStyle(palette.mutedText)
                        .lineLimit(1)
                    Spacer()
                    Text(DashboardDemoData.pct(row.changePct))
                        .font(.system(size: 10, weight: .semibold, design: .monospaced))
                        .foregroundStyle(palette.down)
                }
            }
        }
        .padding(10)
        .background(palette.panelElevated)
        .overlay(RoundedRectangle(cornerRadius: 6).stroke(palette.border, lineWidth: 1))
        .clipShape(RoundedRectangle(cornerRadius: 6))
    }

    private var globalSnapshotBlock: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("全球快照")
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(palette.mutedText)
            ForEach(DashboardDemoData.globalSnapshot) { row in
                HStack {
                    VStack(alignment: .leading, spacing: 1) {
                        Text(row.symbol)
                            .font(.system(size: 10, weight: .semibold, design: .monospaced))
                            .foregroundStyle(palette.primaryText)
                        Text(row.name)
                            .font(.system(size: 9))
                            .foregroundStyle(palette.mutedText)
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 1) {
                        Text(DashboardDemoData.price(row.last))
                            .font(.system(size: 10, design: .monospaced))
                            .foregroundStyle(palette.secondaryText)
                        Text(DashboardDemoData.pct(row.changePct))
                            .font(.system(size: 10, weight: .semibold, design: .monospaced))
                            .foregroundStyle(palette.change(row.changePct))
                    }
                }
            }
        }
        .padding(10)
        .background(palette.panelElevated)
        .overlay(RoundedRectangle(cornerRadius: 6).stroke(palette.border, lineWidth: 1))
        .clipShape(RoundedRectangle(cornerRadius: 6))
    }

    private var marketHoursBlock: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("交易时段")
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(palette.mutedText)
            ForEach(DashboardDemoData.sessions) { session in
                HStack(spacing: 8) {
                    Circle()
                        .fill(session.isOpen ? palette.live : palette.mutedText)
                        .frame(width: 6, height: 6)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(session.name)
                            .font(.system(size: 10, weight: .medium))
                            .foregroundStyle(palette.primaryText)
                        Text(session.localHours)
                            .font(.system(size: 9, design: .monospaced))
                            .foregroundStyle(palette.mutedText)
                    }
                    Spacer()
                    Text(session.status)
                        .font(.system(size: 9, weight: .semibold))
                        .foregroundStyle(session.isOpen ? palette.live : palette.secondaryText)
                }
            }
        }
        .padding(10)
        .background(palette.panelElevated)
        .overlay(RoundedRectangle(cornerRadius: 6).stroke(palette.border, lineWidth: 1))
        .clipShape(RoundedRectangle(cornerRadius: 6))
    }
}

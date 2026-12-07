//
//  PortfolioBoardView.swift
//  mystabx
//
//  P4 组合：Fincept Portfolio 风 — 净值摘要、持仓地图/配置、持仓表、成交演示。
//  演示数据；不接 CTP / 不编造成交权威。
//

import SwiftUI

struct PortfolioBoardView: View {
    let palette: TerminalPalette

    @State private var selectedSymbol: String?
    @State private var navWindow: NavWindow = .m1

    private var book: DemoPortfolioBook { DemoPortfolioBook.shared }

    var body: some View {
        GeometryReader { geo in
            let wide = geo.size.width >= 980
            let midH = max(180, geo.size.height * 0.34)
            let fillsH = max(140, geo.size.height * 0.24)

            VStack(spacing: 0) {
                summaryStrip
                if wide {
                    HStack(spacing: 8) {
                        allocationMap
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                        navChart
                            .frame(width: max(280, geo.size.width * 0.38))
                            .frame(maxHeight: .infinity)
                    }
                    .padding(8)
                    .frame(height: midH)
                } else {
                    VStack(spacing: 8) {
                        allocationMap
                            .frame(maxWidth: .infinity)
                            .frame(height: midH * 0.55)
                        navChart
                            .frame(maxWidth: .infinity)
                            .frame(height: midH * 0.45)
                    }
                    .padding(8)
                }
                holdingsTable
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                fillsTable
                    .frame(height: fillsH)
            }
        }
        .background(palette.canvas)
        .onAppear {
            if selectedSymbol == nil {
                selectedSymbol = book.holdings.first?.symbol
            }
        }
    }

    // MARK: - Summary (净值摘要)

    private var summaryStrip: some View {
        HStack(spacing: 0) {
            Text("PORTFOLIO")
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .foregroundStyle(palette.accent)
                .padding(.trailing, 8)
            Text("组合")
                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                .foregroundStyle(palette.primaryText)
                .padding(.trailing, 12)

            kpi("净值 NAV", book.navText, palette.primaryText)
            kpi("今日盈亏", book.dayPnlText, palette.change(book.dayPnlPct))
            kpi("浮动盈亏", book.unrealizedText, palette.change(book.unrealizedPct))
            kpi("可用资金", book.cashText, palette.secondaryText)
            kpi("持仓数", "\(book.holdings.count)", palette.secondaryText)

            Spacer(minLength: 8)
            Text("DEMO · 仿真组合")
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .foregroundStyle(palette.mutedText)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 10)
        .background(palette.panel)
        .overlay(alignment: .bottom) {
            Rectangle().fill(palette.border).frame(height: 1)
        }
    }

    private func kpi(_ label: String, _ value: String, _ color: Color) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label.uppercased())
                .font(.system(size: 8, weight: .bold, design: .monospaced))
                .foregroundStyle(palette.mutedText)
            Text(value)
                .font(.system(size: 13, weight: .bold, design: .monospaced))
                .foregroundStyle(color)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .padding(.horizontal, 10)
        .frame(minWidth: 88, alignment: .leading)
        .overlay(alignment: .trailing) {
            Rectangle().fill(palette.hairline).frame(width: 1)
        }
    }

    // MARK: - Allocation map (持仓地图 / 配置)

    private var allocationMap: some View {
        VStack(alignment: .leading, spacing: 0) {
            sectionHeader("HEATMAP", subtitle: "持仓地图 · 配置")
            GeometryReader { geo in
                let items = book.holdings
                let cols = geo.size.width >= 420 ? 4 : (geo.size.width >= 280 ? 3 : 2)
                let rows = Int(ceil(Double(items.count) / Double(cols)))
                let gap: CGFloat = 6
                let cellW = (geo.size.width - gap * CGFloat(cols - 1)) / CGFloat(cols)
                let cellH = max(52, (geo.size.height - gap * CGFloat(max(rows - 1, 0))) / CGFloat(max(rows, 1)))

                VStack(spacing: gap) {
                    ForEach(0..<rows, id: \.self) { r in
                        HStack(spacing: gap) {
                            ForEach(0..<cols, id: \.self) { c in
                                let idx = r * cols + c
                                if idx < items.count {
                                    let h = items[idx]
                                    allocationCell(h)
                                        .frame(width: cellW, height: cellH)
                                } else {
                                    Color.clear.frame(width: cellW, height: cellH)
                                }
                            }
                        }
                    }
                }
            }
            .padding(8)

            // Weight bars (配置)
            VStack(spacing: 4) {
                ForEach(book.sectorWeights) { s in
                    HStack(spacing: 8) {
                        Text(s.name)
                            .font(.system(size: 10, design: .monospaced))
                            .foregroundStyle(palette.secondaryText)
                            .frame(width: 56, alignment: .leading)
                        GeometryReader { g in
                            ZStack(alignment: .leading) {
                                Rectangle().fill(palette.canvas)
                                Rectangle()
                                    .fill(palette.accent.opacity(0.45))
                                    .frame(width: max(2, g.size.width * s.weight))
                            }
                        }
                        .frame(height: 10)
                        Text(String(format: "%.0f%%", s.weight * 100))
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundStyle(palette.mutedText)
                            .frame(width: 36, alignment: .trailing)
                    }
                }
            }
            .padding(.horizontal, 10)
            .padding(.bottom, 10)
        }
        .background(palette.panel)
        .overlay(Rectangle().stroke(palette.border, lineWidth: 1))
    }

    private func allocationCell(_ h: DemoHolding) -> some View {
        let sel = selectedSymbol == h.symbol
        return Button {
            selectedSymbol = h.symbol
        } label: {
            VStack(alignment: .leading, spacing: 4) {
                Text(h.symbol)
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundStyle(palette.primaryText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Text(h.name)
                    .font(.system(size: 9, design: .monospaced))
                    .foregroundStyle(palette.secondaryText)
                    .lineLimit(1)
                Spacer(minLength: 0)
                HStack {
                    Text(String(format: "%.1f%%", h.weight * 100))
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundStyle(palette.mutedText)
                    Spacer()
                    Text(DashboardDemoData.pct(h.pnlPct))
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundStyle(palette.change(h.pnlPct))
                }
            }
            .padding(8)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(heatColor(h.pnlPct).opacity(0.28))
            .overlay(Rectangle().stroke(sel ? palette.accent : palette.border, lineWidth: sel ? 1.5 : 1))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func heatColor(_ pct: Double) -> Color {
        pct >= 0 ? palette.up : palette.down
    }

    // MARK: - NAV chart

    private var navChart: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                sectionHeaderInline("NAV", subtitle: "净值曲线")
                Spacer()
                ForEach(NavWindow.allCases) { w in
                    Button {
                        navWindow = w
                    } label: {
                        Text(w.title)
                            .font(.system(size: 9, weight: .bold, design: .monospaced))
                            .foregroundStyle(navWindow == w ? palette.accent : palette.mutedText)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 4)
                            .background(navWindow == w ? palette.accentSoft : Color.clear)
                            .overlay(Rectangle().stroke(navWindow == w ? palette.accent.opacity(0.6) : palette.border, lineWidth: 1))
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(palette.panelElevated)
            .overlay(alignment: .bottom) {
                Rectangle().fill(palette.hairline).frame(height: 1)
            }

            DemoNavChart(values: book.navSeries(for: navWindow), palette: palette)
                .padding(8)
                .frame(maxWidth: .infinity, maxHeight: .infinity)

            Text("演示净值 · 非实盘估值；后续接 Runtime / 账户。")
                .font(.system(size: 10, design: .monospaced))
                .foregroundStyle(palette.mutedText)
                .padding(.horizontal, 10)
                .padding(.bottom, 8)
        }
        .background(palette.panel)
        .overlay(Rectangle().stroke(palette.border, lineWidth: 1))
    }

    // MARK: - Holdings table

    private var holdingsTable: some View {
        VStack(spacing: 0) {
            sectionHeader("HOLDINGS", subtitle: "持仓表")
            HStack(spacing: 8) {
                col("合约", flex: true)
                col("名称", width: 72)
                col("方向", width: 36)
                col("手数", width: 44, trail: true)
                col("成本", width: 72, trail: true)
                col("现价", width: 72, trail: true)
                col("市值", width: 80, trail: true)
                col("权重", width: 48, trail: true)
                col("浮盈%", width: 56, trail: true)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(palette.canvas.opacity(0.55))

            ScrollView {
                VStack(spacing: 0) {
                    ForEach(book.holdings) { h in
                        let sel = selectedSymbol == h.symbol
                        Button {
                            selectedSymbol = h.symbol
                        } label: {
                            HStack(spacing: 8) {
                                Text(h.symbol)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                Text(h.name)
                                    .foregroundStyle(palette.secondaryText)
                                    .frame(width: 72, alignment: .leading)
                                    .lineLimit(1)
                                Text(h.side == .buy ? "多" : "空")
                                    .foregroundStyle(h.side == .buy ? palette.up : palette.down)
                                    .frame(width: 36)
                                Text("\(h.qty)")
                                    .frame(width: 44, alignment: .trailing)
                                Text(DashboardDemoData.price(h.avgPrice))
                                    .frame(width: 72, alignment: .trailing)
                                Text(DashboardDemoData.price(h.last))
                                    .foregroundStyle(palette.accent)
                                    .frame(width: 72, alignment: .trailing)
                                Text(book.money(h.marketValue))
                                    .frame(width: 80, alignment: .trailing)
                                Text(String(format: "%.1f%%", h.weight * 100))
                                    .frame(width: 48, alignment: .trailing)
                                Text(DashboardDemoData.pct(h.pnlPct))
                                    .foregroundStyle(palette.change(h.pnlPct))
                                    .frame(width: 56, alignment: .trailing)
                            }
                            .font(.system(size: 11, design: .monospaced))
                            .foregroundStyle(palette.primaryText)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 7)
                            .frame(maxWidth: .infinity, minHeight: 32, alignment: .leading)
                            .background(sel ? palette.accentSoft : Color.clear)
                            .overlay(alignment: .leading) {
                                Rectangle()
                                    .fill(sel ? palette.accent : Color.clear)
                                    .frame(width: 2)
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        Divider().overlay(palette.hairline)
                    }
                }
            }
        }
        .background(palette.panel)
        .overlay(alignment: .top) {
            Rectangle().fill(palette.border).frame(height: 1)
        }
    }

    // MARK: - Fills (成交演示)

    private var fillsTable: some View {
        VStack(spacing: 0) {
            sectionHeader("FILLS", subtitle: "成交演示")
            HStack(spacing: 8) {
                col("时间", width: 64)
                col("成交号", width: 72)
                col("合约", flex: true)
                col("方向", width: 36)
                col("价格", width: 72, trail: true)
                col("手数", width: 44, trail: true)
                col("手续费", width: 64, trail: true)
                col("来源", width: 56, trail: true)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(palette.canvas.opacity(0.55))

            ScrollView {
                VStack(spacing: 0) {
                    ForEach(book.fills) { f in
                        HStack(spacing: 8) {
                            Text(f.time).frame(width: 64, alignment: .leading)
                            Text(f.id).frame(width: 72, alignment: .leading)
                            Text(f.symbol).frame(maxWidth: .infinity, alignment: .leading)
                            Text(f.side == .buy ? "买" : "卖")
                                .foregroundStyle(f.side == .buy ? palette.up : palette.down)
                                .frame(width: 36)
                            Text(DashboardDemoData.price(f.price))
                                .frame(width: 72, alignment: .trailing)
                            Text("\(f.qty)")
                                .frame(width: 44, alignment: .trailing)
                            Text(f.fee)
                                .frame(width: 64, alignment: .trailing)
                            Text(f.source)
                                .foregroundStyle(palette.mutedText)
                                .frame(width: 56, alignment: .trailing)
                        }
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundStyle(palette.primaryText)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .frame(minHeight: 28)
                        Divider().overlay(palette.hairline)
                    }
                }
            }
        }
        .background(palette.panel)
        .overlay(alignment: .top) {
            Rectangle().fill(palette.border).frame(height: 1)
        }
    }

    // MARK: - Shared chrome

    private func sectionHeader(_ title: String, subtitle: String) -> some View {
        HStack(spacing: 8) {
            Rectangle()
                .fill(palette.accent)
                .frame(width: 3, height: 12)
            Text(title)
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .foregroundStyle(palette.secondaryText)
            Text(subtitle)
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
    }

    private func sectionHeaderInline(_ title: String, subtitle: String) -> some View {
        HStack(spacing: 8) {
            Rectangle()
                .fill(palette.accent)
                .frame(width: 3, height: 12)
            Text(title)
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .foregroundStyle(palette.secondaryText)
            Text(subtitle)
                .font(.system(size: 10, design: .monospaced))
                .foregroundStyle(palette.mutedText)
        }
    }

    private func col(_ title: String, width: CGFloat? = nil, flex: Bool = false, trail: Bool = false) -> some View {
        Text(title)
            .font(.system(size: 9, weight: .bold, design: .monospaced))
            .foregroundStyle(palette.mutedText)
            .frame(maxWidth: flex ? .infinity : nil, alignment: trail ? .trailing : .leading)
            .frame(width: width, alignment: trail ? .trailing : .leading)
    }
}

// MARK: - Demo book

enum NavWindow: String, CaseIterable, Identifiable {
    case w1, m1, m3, ytd

    var id: String { rawValue }

    var title: String {
        switch self {
        case .w1: return "1W"
        case .m1: return "1M"
        case .m3: return "3M"
        case .ytd: return "YTD"
        }
    }

    var points: Int {
        switch self {
        case .w1: return 7
        case .m1: return 22
        case .m3: return 66
        case .ytd: return 120
        }
    }
}

struct DemoHolding: Identifiable {
    var id: String { symbol }
    var symbol: String
    var name: String
    var side: TradeSide
    var qty: Int
    var avgPrice: Double
    var last: Double
    var weight: Double
    var sector: String

    var marketValue: Double { Double(qty) * last * 300 } // demo multiplier
    var pnlPct: Double { (last - avgPrice) / avgPrice * 100 * (side == .buy ? 1 : -1) }
}

struct DemoFill: Identifiable {
    var id: String
    var time: String
    var symbol: String
    var side: TradeSide
    var price: Double
    var qty: Int
    var fee: String
    var source: String
}

struct DemoSectorWeight: Identifiable {
    var id: String { name }
    var name: String
    var weight: Double
}

struct DemoPortfolioBook {
    static let shared = DemoPortfolioBook()

    let nav = 2_486_420.0
    let dayPnl = 18_640.0
    let dayPnlPct = 0.76
    let unrealized = 42_180.0
    let unrealizedPct = 1.72
    let cash = 386_500.0

    var navText: String { money(nav) }
    var dayPnlText: String { signedMoney(dayPnl) + "  " + DashboardDemoData.pct(dayPnlPct) }
    var unrealizedText: String { signedMoney(unrealized) }
    var cashText: String { money(cash) }

    let holdings: [DemoHolding] = [
        .init(symbol: "IF2603", name: "沪深300", side: .buy, qty: 2, avgPrice: 4110, last: 4128.6, weight: 0.28, sector: "股指"),
        .init(symbol: "IC2603", name: "中证500", side: .sell, qty: 1, avgPrice: 5850, last: 5821.4, weight: 0.18, sector: "股指"),
        .init(symbol: "rb2705", name: "螺纹钢", side: .buy, qty: 8, avgPrice: 3420, last: 3482, weight: 0.16, sector: "黑色"),
        .init(symbol: "i2705", name: "铁矿石", side: .buy, qty: 4, avgPrice: 798, last: 812.5, weight: 0.12, sector: "黑色"),
        .init(symbol: "cu2603", name: "铜", side: .buy, qty: 2, avgPrice: 76200, last: 76840, weight: 0.14, sector: "有色"),
        .init(symbol: "au2604", name: "黄金", side: .buy, qty: 1, avgPrice: 612, last: 618.4, weight: 0.08, sector: "贵金属"),
        .init(symbol: "sc2603", name: "原油", side: .sell, qty: 2, avgPrice: 556, last: 548.7, weight: 0.04, sector: "能源"),
    ]

    var sectorWeights: [DemoSectorWeight] {
        var map: [String: Double] = [:]
        for h in holdings { map[h.sector, default: 0] += h.weight }
        return map.map { DemoSectorWeight(name: $0.key, weight: $0.value) }
            .sorted { $0.weight > $1.weight }
    }

    let fills: [DemoFill] = [
        .init(id: "F8A21C", time: "14:22:08", symbol: "rb2705", side: .buy, price: 3478, qty: 2, fee: "24.6", source: "SIM"),
        .init(id: "F7B90E", time: "13:05:41", symbol: "IF2603", side: .buy, price: 4122, qty: 1, fee: "38.0", source: "SIM"),
        .init(id: "F6C44A", time: "11:18:03", symbol: "cu2603", side: .buy, price: 76610, qty: 1, fee: "42.2", source: "SIM"),
        .init(id: "F5D12F", time: "10:41:55", symbol: "IC2603", side: .sell, price: 5835, qty: 1, fee: "36.8", source: "SIM"),
        .init(id: "F4E87B", time: "09:52:17", symbol: "i2705", side: .buy, price: 809, qty: 2, fee: "18.4", source: "SIM"),
        .init(id: "F3F01D", time: "09:35:02", symbol: "au2604", side: .buy, price: 615.2, qty: 1, fee: "12.0", source: "SIM"),
    ]

    func navSeries(for window: NavWindow) -> [Double] {
        var rng: UInt64 = 0xC0FFEE
        func next() -> Double {
            rng = rng &* 6364136223846793005 &+ 1
            return Double(rng % 1000) / 1000
        }
        var v = 100.0
        return (0..<window.points).map { _ in
            v += (next() - 0.42) * 1.4
            return v
        }
    }

    func money(_ v: Double) -> String {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.maximumFractionDigits = 0
        return f.string(from: NSNumber(value: v)) ?? "\(Int(v))"
    }

    func signedMoney(_ v: Double) -> String {
        let s = money(abs(v))
        if v > 0 { return "+\(s)" }
        if v < 0 { return "-\(s)" }
        return s
    }
}

private struct DemoNavChart: View {
    let values: [Double]
    let palette: TerminalPalette

    var body: some View {
        GeometryReader { geo in
            let minV = values.min() ?? 0
            let maxV = values.max() ?? 1
            let span = max(maxV - minV, 0.0001)
            let w = geo.size.width
            let h = geo.size.height

            Path { path in
                for i in 1..<4 {
                    let y = h * CGFloat(i) / 4
                    path.move(to: CGPoint(x: 0, y: y))
                    path.addLine(to: CGPoint(x: w, y: y))
                }
            }
            .stroke(palette.hairline, lineWidth: 1)

            Path { path in
                for (i, v) in values.enumerated() {
                    let x = w * CGFloat(i) / CGFloat(max(values.count - 1, 1))
                    let y = h * (1 - CGFloat((v - minV) / span))
                    if i == 0 { path.move(to: CGPoint(x: x, y: y)) }
                    else { path.addLine(to: CGPoint(x: x, y: y)) }
                }
            }
            .stroke(palette.accent.opacity(0.9), lineWidth: 1.5)

            // Soft fill under curve
            Path { path in
                guard !values.isEmpty else { return }
                for (i, v) in values.enumerated() {
                    let x = w * CGFloat(i) / CGFloat(max(values.count - 1, 1))
                    let y = h * (1 - CGFloat((v - minV) / span))
                    if i == 0 { path.move(to: CGPoint(x: x, y: y)) }
                    else { path.addLine(to: CGPoint(x: x, y: y)) }
                }
                path.addLine(to: CGPoint(x: w, y: h))
                path.addLine(to: CGPoint(x: 0, y: h))
                path.closeSubpath()
            }
            .fill(palette.accent.opacity(0.08))
        }
        .background(palette.canvas)
        .overlay(Rectangle().stroke(palette.border, lineWidth: 1))
    }
}

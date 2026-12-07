//
//  TradeDeskView.swift
//  mystabx
//
//  P3 交易台（「股指」）：自选 + K 线占位 + 盘口/买卖票 + 持仓/委托 blotter。
//  演示数据；不接 CTP / 不编造成交。
//

import SwiftUI

struct TradeDeskView: View {
    let palette: TerminalPalette

    @State private var selected: QuoteTick = DashboardDemoData.indices[0]
    @State private var side: TradeSide = .buy
    @State private var orderType: DemoOrderType = .limit
    @State private var priceText = ""
    @State private var qtyText = "1"
    @State private var blotterTab: BlotterTab = .positions
    @State private var positions: [DemoPosition] = DemoTradeData.seedPositions
    @State private var orders: [DemoOrder] = DemoTradeData.seedOrders
    @State private var ticketNote: String?

    private var watchlist: [QuoteTick] { DashboardDemoData.indices }

    var body: some View {
        GeometryReader { geo in
            let wide = geo.size.width >= 1000
            let blotterH = max(160, geo.size.height * 0.28)

            VStack(spacing: 0) {
                commandStrip
                if wide {
                    HStack(spacing: 0) {
                        watchlistPane
                            .frame(width: max(200, geo.size.width * 0.18))
                        chartPane
                            .frame(maxWidth: .infinity)
                        ticketColumn
                            .frame(width: max(240, geo.size.width * 0.24))
                    }
                    .frame(maxHeight: .infinity)
                } else {
                    HStack(spacing: 0) {
                        watchlistPane
                            .frame(width: 180)
                        chartPane
                            .frame(maxWidth: .infinity)
                    }
                    .frame(maxHeight: .infinity)
                    ticketColumn
                        .frame(height: 220)
                }
                blotterPane
                    .frame(height: blotterH)
            }
        }
        .background(palette.canvas)
        .onAppear {
            if priceText.isEmpty {
                priceText = DashboardDemoData.price(selected.last)
            }
        }
        .onChange(of: selected.symbol) { _, _ in
            priceText = DashboardDemoData.price(selected.last)
            ticketNote = nil
        }
    }

    // MARK: - Command strip

    private var commandStrip: some View {
        HStack(spacing: 10) {
            Text("TRADE")
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .foregroundStyle(palette.accent)
            Text("股指交易台")
                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                .foregroundStyle(palette.primaryText)
            Text(selected.symbol)
                .font(.system(size: 12, weight: .bold, design: .monospaced))
                .foregroundStyle(palette.primaryText)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(palette.accentSoft)
                .overlay(Rectangle().stroke(palette.accent.opacity(0.6), lineWidth: 1))
            Text(selected.name)
                .font(.system(size: 11, design: .monospaced))
                .foregroundStyle(palette.secondaryText)
            Text(DashboardDemoData.price(selected.last))
                .font(.system(size: 12, weight: .bold, design: .monospaced))
                .foregroundStyle(palette.primaryText)
            Text(DashboardDemoData.pct(selected.changePct))
                .font(.system(size: 11, weight: .bold, design: .monospaced))
                .foregroundStyle(palette.change(selected.changePct))
            Spacer()
            Text("SIM · 演示")
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .foregroundStyle(palette.mutedText)
            Text("未接 CTP")
                .font(.system(size: 10, design: .monospaced))
                .foregroundStyle(palette.mutedText)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(palette.panel)
        .overlay(alignment: .bottom) {
            Rectangle().fill(palette.border).frame(height: 1)
        }
    }

    // MARK: - Watchlist

    private var watchlistPane: some View {
        VStack(alignment: .leading, spacing: 0) {
            sectionHeader("WATCHLIST", subtitle: "自选")
            HStack(spacing: 6) {
                Text("合约").frame(maxWidth: .infinity, alignment: .leading)
                Text("最新").frame(width: 64, alignment: .trailing)
                Text("%").frame(width: 52, alignment: .trailing)
            }
            .font(.system(size: 9, weight: .bold, design: .monospaced))
            .foregroundStyle(palette.mutedText)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(palette.canvas.opacity(0.55))

            ScrollView {
                VStack(spacing: 0) {
                    ForEach(watchlist) { row in
                        let isSel = selected.symbol == row.symbol
                        Button {
                            selected = row
                        } label: {
                            HStack(spacing: 6) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(row.symbol)
                                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                                        .foregroundStyle(palette.primaryText)
                                    Text(row.name)
                                        .font(.system(size: 9, design: .monospaced))
                                        .foregroundStyle(palette.mutedText)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                Text(DashboardDemoData.price(row.last))
                                    .font(.system(size: 11, design: .monospaced))
                                    .foregroundStyle(palette.accent)
                                    .frame(width: 64, alignment: .trailing)
                                Text(DashboardDemoData.pct(row.changePct))
                                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                                    .foregroundStyle(palette.change(row.changePct))
                                    .frame(width: 52, alignment: .trailing)
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 8)
                            .frame(maxWidth: .infinity, minHeight: 40, alignment: .leading)
                            .background(isSel ? palette.accentSoft : Color.clear)
                            .overlay(alignment: .leading) {
                                Rectangle()
                                    .fill(isSel ? palette.accent : Color.clear)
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
        .overlay(alignment: .trailing) {
            Rectangle().fill(palette.border).frame(width: 1)
        }
    }

    // MARK: - Chart

    private var chartPane: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                sectionHeaderInline("CHART", subtitle: "K 线占位")
                Spacer()
                ForEach(["1m", "5m", "15m", "1H", "1D"], id: \.self) { tf in
                    Text(tf)
                        .font(.system(size: 9, weight: .bold, design: .monospaced))
                        .foregroundStyle(tf == "5m" ? palette.accent : palette.mutedText)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 4)
                        .background(tf == "5m" ? palette.accentSoft : Color.clear)
                        .overlay(Rectangle().stroke(tf == "5m" ? palette.accent.opacity(0.6) : palette.border, lineWidth: 1))
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(palette.panelElevated)
            .overlay(alignment: .bottom) {
                Rectangle().fill(palette.hairline).frame(height: 1)
            }

            DemoCandleChart(seed: selected.symbol, upBias: selected.changePct >= 0, palette: palette)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(8)

            Text("演示 K 线 · 后续接 CTP / 历史；缺数据不编造成交。")
                .font(.system(size: 10, design: .monospaced))
                .foregroundStyle(palette.mutedText)
                .padding(.horizontal, 12)
                .padding(.bottom, 8)
        }
        .background(palette.panel)
        .overlay(alignment: .trailing) {
            Rectangle().fill(palette.border).frame(width: 1)
        }
    }

    // MARK: - Depth + ticket

    private var ticketColumn: some View {
        VStack(spacing: 0) {
            sectionHeader("DEPTH", subtitle: "盘口")
            depthLadder
                .frame(height: 140)
            sectionHeader("TICKET", subtitle: "买卖票")
            orderTicket
                .frame(maxHeight: .infinity)
        }
        .background(palette.panel)
    }

    private var depthLadder: some View {
        let levels = DemoTradeData.depth(for: selected)
        return HStack(alignment: .top, spacing: 0) {
            VStack(spacing: 0) {
                Text("卖盘")
                    .font(.system(size: 9, weight: .bold, design: .monospaced))
                    .foregroundStyle(palette.down)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 4)
                ForEach(levels.asks.reversed()) { lv in
                    depthRow(lv, color: palette.down)
                }
            }
            Rectangle().fill(palette.border).frame(width: 1)
            VStack(spacing: 0) {
                Text("买盘")
                    .font(.system(size: 9, weight: .bold, design: .monospaced))
                    .foregroundStyle(palette.up)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 4)
                ForEach(levels.bids) { lv in
                    depthRow(lv, color: palette.up)
                }
            }
        }
        .padding(.horizontal, 6)
        .background(palette.canvas.opacity(0.4))
    }

    private func depthRow(_ lv: DepthLevel, color: Color) -> some View {
        HStack {
            Text(DashboardDemoData.price(lv.price))
                .foregroundStyle(color)
            Spacer()
            Text("\(lv.volume)")
                .foregroundStyle(palette.secondaryText)
        }
        .font(.system(size: 10, design: .monospaced))
        .padding(.horizontal, 6)
        .padding(.vertical, 3)
        .contentShape(Rectangle())
        .onTapGesture {
            priceText = DashboardDemoData.price(lv.price)
        }
    }

    private var orderTicket: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                sideChip(.buy, title: "买入")
                sideChip(.sell, title: "卖出")
            }

            HStack(spacing: 6) {
                typeChip(.limit, title: "限价")
                typeChip(.market, title: "市价")
            }

            labeledField("价格", text: $priceText, enabled: orderType == .limit)
            labeledField("手数", text: $qtyText, enabled: true)

            HStack(spacing: 8) {
                Button(action: submitOrder) {
                    Text(side == .buy ? "确认买入" : "确认卖出")
                        .font(.system(size: 12, weight: .bold, design: .monospaced))
                        .foregroundStyle(palette.primaryText)
                        .frame(maxWidth: .infinity, minHeight: 36)
                        .background(side == .buy ? palette.up.opacity(0.35) : palette.down.opacity(0.35))
                        .overlay(Rectangle().stroke(side == .buy ? palette.up : palette.down, lineWidth: 1))
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                Button {
                    priceText = DashboardDemoData.price(selected.last)
                    qtyText = "1"
                    ticketNote = nil
                } label: {
                    Text("重置")
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundStyle(palette.secondaryText)
                        .frame(width: 64)
                        .frame(minHeight: 36)
                        .overlay(Rectangle().stroke(palette.border, lineWidth: 1))
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }

            if let ticketNote {
                Text(ticketNote)
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundStyle(palette.accent)
            }

            Text("本地演示委托列表；不路由 Gateway / CTP。")
                .font(.system(size: 9, design: .monospaced))
                .foregroundStyle(palette.mutedText)

            Spacer(minLength: 0)
        }
        .padding(10)
    }

    private func sideChip(_ value: TradeSide, title: String) -> some View {
        Button {
            side = value
        } label: {
            Text(title)
                .font(.system(size: 11, weight: .bold, design: .monospaced))
                .foregroundStyle(side == value ? (value == .buy ? palette.up : palette.down) : palette.secondaryText)
                .frame(maxWidth: .infinity, minHeight: 30)
                .background(side == value ? (value == .buy ? palette.up.opacity(0.18) : palette.down.opacity(0.18)) : palette.panelElevated)
                .overlay(Rectangle().stroke(side == value ? (value == .buy ? palette.up : palette.down) : palette.border, lineWidth: 1))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func typeChip(_ value: DemoOrderType, title: String) -> some View {
        Button {
            orderType = value
        } label: {
            Text(title)
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .foregroundStyle(orderType == value ? palette.accent : palette.secondaryText)
                .frame(maxWidth: .infinity, minHeight: 28)
                .background(orderType == value ? palette.accentSoft : palette.panelElevated)
                .overlay(Rectangle().stroke(orderType == value ? palette.accent.opacity(0.7) : palette.border, lineWidth: 1))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func labeledField(_ title: String, text: Binding<String>, enabled: Bool) -> some View {
        HStack(spacing: 8) {
            Text(title)
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .foregroundStyle(palette.mutedText)
                .frame(width: 36, alignment: .leading)
            TextField(title, text: text)
                .textFieldStyle(.plain)
                .font(.system(size: 12, design: .monospaced))
                .foregroundStyle(enabled ? palette.primaryText : palette.mutedText)
                .disabled(!enabled)
                .padding(.horizontal, 8)
                .padding(.vertical, 6)
                .frame(maxWidth: .infinity, minHeight: 30)
                .background(palette.canvas)
                .overlay(Rectangle().stroke(palette.border, lineWidth: 1))
        }
    }

    private func submitOrder() {
        let qty = Int(qtyText) ?? 0
        guard qty > 0 else {
            ticketNote = "手数无效"
            return
        }
        let px: Double
        if orderType == .market {
            px = selected.last
        } else {
            let cleaned = priceText.replacingOccurrences(of: ",", with: "")
            guard let parsed = Double(cleaned), parsed > 0 else {
                ticketNote = "价格无效"
                return
            }
            px = parsed
        }
        let order = DemoOrder(
            id: UUID().uuidString.prefix(8).description.uppercased(),
            symbol: selected.symbol,
            side: side,
            type: orderType,
            price: px,
            qty: qty,
            status: "已受理",
            time: DemoTradeData.nowStamp()
        )
        orders.insert(order, at: 0)
        blotterTab = .orders
        ticketNote = "演示委托 \(order.id) 已写入 blotter"
    }

    // MARK: - Blotter

    private var blotterPane: some View {
        VStack(spacing: 0) {
            HStack(spacing: 6) {
                ForEach(BlotterTab.allCases) { tab in
                    Button {
                        blotterTab = tab
                    } label: {
                        Text(tab.title)
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundStyle(blotterTab == tab ? palette.accent : palette.secondaryText)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .frame(minHeight: 28)
                            .background(blotterTab == tab ? palette.accentSoft : Color.clear)
                            .overlay(Rectangle().stroke(blotterTab == tab ? palette.accent.opacity(0.7) : palette.border, lineWidth: 1))
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
                Spacer()
                Text("BLOTTER")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundStyle(palette.mutedText)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(palette.panelElevated)
            .overlay(alignment: .bottom) {
                Rectangle().fill(palette.hairline).frame(height: 1)
            }

            Group {
                switch blotterTab {
                case .positions:
                    positionsTable
                case .orders:
                    ordersTable
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background(palette.panel)
        .overlay(alignment: .top) {
            Rectangle().fill(palette.border).frame(height: 1)
        }
    }

    private var positionsTable: some View {
        VStack(spacing: 0) {
            blotterHeader(["合约", "方向", "手数", "均价", "浮盈", "占用"])
            ScrollView {
                VStack(spacing: 0) {
                    ForEach(positions) { p in
                        HStack(spacing: 8) {
                            Text(p.symbol).frame(maxWidth: .infinity, alignment: .leading)
                            Text(p.side == .buy ? "多" : "空")
                                .foregroundStyle(p.side == .buy ? palette.up : palette.down)
                                .frame(width: 40)
                            Text("\(p.qty)").frame(width: 48, alignment: .trailing)
                            Text(DashboardDemoData.price(p.avgPrice)).frame(width: 72, alignment: .trailing)
                            Text(DashboardDemoData.pct(p.pnlPct))
                                .foregroundStyle(palette.change(p.pnlPct))
                                .frame(width: 64, alignment: .trailing)
                            Text(p.margin).frame(width: 72, alignment: .trailing)
                        }
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundStyle(palette.primaryText)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 7)
                        .frame(minHeight: 30)
                        Divider().overlay(palette.hairline)
                    }
                }
            }
        }
    }

    private var ordersTable: some View {
        VStack(spacing: 0) {
            blotterHeader(["时间", "ID", "合约", "方向", "类型", "价格", "手数", "状态"])
            ScrollView {
                VStack(spacing: 0) {
                    ForEach(orders) { o in
                        HStack(spacing: 8) {
                            Text(o.time).frame(width: 56, alignment: .leading)
                            Text(o.id).frame(width: 72, alignment: .leading)
                            Text(o.symbol).frame(maxWidth: .infinity, alignment: .leading)
                            Text(o.side == .buy ? "买" : "卖")
                                .foregroundStyle(o.side == .buy ? palette.up : palette.down)
                                .frame(width: 32)
                            Text(o.type == .limit ? "限" : "市").frame(width: 32)
                            Text(DashboardDemoData.price(o.price)).frame(width: 72, alignment: .trailing)
                            Text("\(o.qty)").frame(width: 40, alignment: .trailing)
                            Text(o.status).frame(width: 56, alignment: .trailing)
                        }
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundStyle(palette.primaryText)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 7)
                        .frame(minHeight: 30)
                        Divider().overlay(palette.hairline)
                    }
                }
            }
        }
    }

    private func blotterHeader(_ cols: [String]) -> some View {
        HStack(spacing: 8) {
            ForEach(Array(cols.enumerated()), id: \.offset) { idx, title in
                Text(title)
                    .frame(maxWidth: idx == flexibleIndex(cols) ? .infinity : nil, alignment: .leading)
                    .frame(width: blotterWidth(title), alignment: title == "价格" || title == "手数" || title == "浮盈" || title == "占用" || title == "均价" ? .trailing : .leading)
            }
        }
        .font(.system(size: 9, weight: .bold, design: .monospaced))
        .foregroundStyle(palette.mutedText)
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(palette.canvas.opacity(0.55))
    }

    private func flexibleIndex(_ cols: [String]) -> Int {
        cols.firstIndex(of: "合约") ?? 0
    }

    private func blotterWidth(_ title: String) -> CGFloat? {
        switch title {
        case "时间": return 56
        case "ID": return 72
        case "方向": return 40
        case "类型": return 32
        case "价格", "均价": return 72
        case "手数": return 48
        case "浮盈", "占用", "状态": return 64
        default: return nil
        }
    }

    // MARK: - Headers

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
}

// MARK: - Demo models

enum TradeSide: String {
    case buy
    case sell
}

enum DemoOrderType: String {
    case limit
    case market
}

enum BlotterTab: String, CaseIterable, Identifiable {
    case positions
    case orders

    var id: String { rawValue }

    var title: String {
        switch self {
        case .positions: return "持仓"
        case .orders: return "委托"
        }
    }
}

struct DepthLevel: Identifiable {
    var id: String { "\(price)-\(volume)" }
    var price: Double
    var volume: Int
}

struct DemoPosition: Identifiable {
    var id: String { symbol }
    var symbol: String
    var side: TradeSide
    var qty: Int
    var avgPrice: Double
    var pnlPct: Double
    var margin: String
}

struct DemoOrder: Identifiable {
    var id: String
    var symbol: String
    var side: TradeSide
    var type: DemoOrderType
    var price: Double
    var qty: Int
    var status: String
    var time: String
}

enum DemoTradeData {
    static let seedPositions: [DemoPosition] = [
        .init(symbol: "IF2603", side: .buy, qty: 2, avgPrice: 4110.0, pnlPct: 0.45, margin: "18.4万"),
        .init(symbol: "IC2603", side: .sell, qty: 1, avgPrice: 5850.0, pnlPct: -0.49, margin: "12.1万"),
    ]

    static let seedOrders: [DemoOrder] = [
        .init(id: "D0A1B2", symbol: "IH2603", side: .buy, type: .limit, price: 2680, qty: 1, status: "未成交", time: "09:41:12"),
        .init(id: "C9E8F7", symbol: "IM2603", side: .sell, type: .limit, price: 6420, qty: 2, status: "部分", time: "09:38:55"),
    ]

    static func depth(for tick: QuoteTick) -> (bids: [DepthLevel], asks: [DepthLevel]) {
        let step = max(tick.last * 0.0004, 0.2)
        let asks = (1...5).map { i in
            DepthLevel(price: tick.last + step * Double(i), volume: 12 + i * 3)
        }
        let bids = (1...5).map { i in
            DepthLevel(price: tick.last - step * Double(i), volume: 10 + i * 4)
        }
        return (bids, asks)
    }

    static func nowStamp() -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "HH:mm:ss"
        return f.string(from: Date())
    }
}

private struct DemoCandleChart: View {
    let seed: String
    let upBias: Bool
    let palette: TerminalPalette

    var body: some View {
        GeometryReader { geo in
            let candles = Self.series(seed: seed, biasUp: upBias)
            let minV = candles.map(\.low).min() ?? 0
            let maxV = candles.map(\.high).max() ?? 1
            let span = max(maxV - minV, 0.0001)
            let w = geo.size.width
            let h = geo.size.height
            let n = candles.count
            let candleW = max(3, w / CGFloat(n) * 0.55)

            // Grid
            Path { path in
                for i in 1..<4 {
                    let y = h * CGFloat(i) / 4
                    path.move(to: CGPoint(x: 0, y: y))
                    path.addLine(to: CGPoint(x: w, y: y))
                }
            }
            .stroke(palette.hairline, lineWidth: 1)

            ForEach(Array(candles.enumerated()), id: \.offset) { i, c in
                let x = w * (CGFloat(i) + 0.5) / CGFloat(n)
                let yHigh = h * (1 - CGFloat((c.high - minV) / span))
                let yLow = h * (1 - CGFloat((c.low - minV) / span))
                let yOpen = h * (1 - CGFloat((c.open - minV) / span))
                let yClose = h * (1 - CGFloat((c.close - minV) / span))
                let up = c.close >= c.open
                let color = up ? palette.up : palette.down

                Path { path in
                    path.move(to: CGPoint(x: x, y: yHigh))
                    path.addLine(to: CGPoint(x: x, y: yLow))
                }
                .stroke(color, lineWidth: 1)

                Rectangle()
                    .fill(color.opacity(0.85))
                    .frame(width: candleW, height: max(2, abs(yClose - yOpen)))
                    .position(x: x, y: (yOpen + yClose) / 2)
            }
        }
        .background(palette.canvas)
        .overlay(Rectangle().stroke(palette.border, lineWidth: 1))
    }

    private struct Candle {
        var open: Double
        var high: Double
        var low: Double
        var close: Double
    }

    private static func series(seed: String, biasUp: Bool) -> [Candle] {
        var rng = seed.unicodeScalars.reduce(UInt64(0)) { $0 &+ UInt64($1.value) }
        func next() -> Double {
            rng = rng &* 6364136223846793005 &+ 1
            return Double(rng % 1000) / 1000
        }
        var price = 100.0
        return (0..<40).map { _ in
            let drift = biasUp ? 0.08 : -0.05
            let open = price
            let close = open + (next() - 0.45 + drift) * 2.2
            let high = max(open, close) + next() * 0.9
            let low = min(open, close) - next() * 0.9
            price = close
            return Candle(open: open, high: high, low: low, close: close)
        }
    }
}

//
//  MarketsBoardView.swift
//  mystabx
//
//  P2 行情：Fincept Markets — multi-panel quotes + selected chart placeholder.
//

import SwiftUI

struct MarketsBoardView: View {
    let palette: TerminalPalette

    @State private var selected: QuoteTick?
    @State private var panelFilter: MarketsPanel = .all

    private var allPanels: [(MarketsPanel, [QuoteTick])] {
        [
            (.indices, DashboardDemoData.indices),
            (.fx, DashboardDemoData.fx.map { QuoteTick(symbol: $0.pair, name: "FX", last: $0.last, changePct: $0.changePct) }),
            (.commodities, DashboardDemoData.commodities.map { QuoteTick(symbol: $0.pair, name: "商品", last: $0.last, changePct: $0.changePct) }),
            (.movers, DashboardDemoData.gainers.map { QuoteTick(symbol: $0.symbol, name: $0.name, last: 0, changePct: $0.changePct) }),
        ]
    }

    private var visiblePanels: [(MarketsPanel, [QuoteTick])] {
        if panelFilter == .all { return allPanels }
        return allPanels.filter { $0.0 == panelFilter }
    }

    var body: some View {
        GeometryReader { geo in
            let wide = geo.size.width >= 960
            let chartWidth: CGFloat = wide ? max(280, geo.size.width * 0.34) : geo.size.width

            Group {
                if wide {
                    HStack(spacing: 0) {
                        panelsColumn
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                        chartPane
                            .frame(width: chartWidth)
                            .frame(maxHeight: .infinity)
                    }
                } else {
                    VStack(spacing: 0) {
                        panelsColumn
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                        chartPane
                            .frame(height: max(200, geo.size.height * 0.36))
                    }
                }
            }
        }
        .background(palette.canvas)
        .onAppear {
            if selected == nil {
                selected = DashboardDemoData.indices.first
            }
        }
    }

    private var panelsColumn: some View {
        VStack(spacing: 0) {
            filterStrip
            GeometryReader { geo in
                let gap: CGFloat = 8
                let panels = visiblePanels
                let cols = (panelFilter == .all && geo.size.width >= 720) ? 2 : 1
                let rows = Int(ceil(Double(panels.count) / Double(cols)))
                let cellH = max(160, (geo.size.height - gap * CGFloat(max(rows - 1, 0)) - 16) / CGFloat(max(rows, 1)))

                if cols == 1 {
                    ScrollView {
                        VStack(spacing: gap) {
                            ForEach(panels, id: \.0) { panel, rows in
                                quotePanel(title: panel.title, rows: rows)
                                    .frame(maxWidth: .infinity)
                                    .frame(minHeight: panelFilter == .all ? 180 : max(220, geo.size.height - 24))
                            }
                        }
                        .padding(8)
                    }
                } else {
                    VStack(spacing: gap) {
                        ForEach(0..<rows, id: \.self) { r in
                            HStack(spacing: gap) {
                                ForEach(0..<cols, id: \.self) { c in
                                    let idx = r * cols + c
                                    if idx < panels.count {
                                        let item = panels[idx]
                                        quotePanel(title: item.0.title, rows: item.1)
                                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                                    } else {
                                        Color.clear.frame(maxWidth: .infinity)
                                    }
                                }
                            }
                            .frame(height: cellH)
                        }
                    }
                    .padding(8)
                    .frame(width: geo.size.width, height: geo.size.height, alignment: .topLeading)
                }
            }
        }
    }

    private var filterStrip: some View {
        HStack(spacing: 6) {
            Text("MARKETS")
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .foregroundStyle(palette.accent)
            Text("行情面板")
                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                .foregroundStyle(palette.primaryText)
            Spacer()
            ForEach(MarketsPanel.allCases) { panel in
                Button {
                    panelFilter = panel
                } label: {
                    Text(panel.title)
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundStyle(panelFilter == panel ? palette.accent : palette.secondaryText)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .frame(minHeight: 28)
                        .background(panelFilter == panel ? palette.accentSoft : palette.panelElevated)
                        .overlay(Rectangle().stroke(panelFilter == panel ? palette.accent.opacity(0.7) : palette.border, lineWidth: 1))
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            Text("DEMO")
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .foregroundStyle(palette.mutedText)
                .padding(.leading, 4)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(palette.panel)
        .overlay(alignment: .bottom) {
            Rectangle().fill(palette.border).frame(height: 1)
        }
    }

    private func quotePanel(title: String, rows: [QuoteTick]) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                Rectangle()
                    .fill(palette.accent)
                    .frame(width: 3, height: 12)
                Text(title.uppercased())
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundStyle(palette.secondaryText)
                Spacer()
                Text("\(rows.count)")
                    .font(.system(size: 9, weight: .bold, design: .monospaced))
                    .foregroundStyle(palette.mutedText)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(palette.panelElevated)
            .overlay(alignment: .bottom) {
                Rectangle().fill(palette.hairline).frame(height: 1)
            }

            columnHeader

            ScrollView {
                VStack(spacing: 0) {
                    ForEach(rows) { row in
                        let isSel = selected?.symbol == row.symbol
                        Button {
                            selected = row
                        } label: {
                            HStack(spacing: 6) {
                                Text(row.name)
                                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
                                    .foregroundStyle(palette.primaryText)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .lineLimit(1)
                                    .help("\(row.name) · \(row.symbol)")
                                if row.last > 0 {
                                    Text(DashboardDemoData.price(row.last))
                                        .font(.system(size: 11, design: .monospaced))
                                        .foregroundStyle(palette.accent)
                                        .frame(width: 72, alignment: .trailing)
                                    Text(signed(row.changeAbs))
                                        .font(.system(size: 11, design: .monospaced))
                                        .foregroundStyle(palette.change(row.changePct))
                                        .frame(width: 58, alignment: .trailing)
                                } else {
                                    Text("—")
                                        .font(.system(size: 11, design: .monospaced))
                                        .foregroundStyle(palette.mutedText)
                                        .frame(width: 72, alignment: .trailing)
                                    Text("—")
                                        .font(.system(size: 11, design: .monospaced))
                                        .foregroundStyle(palette.mutedText)
                                        .frame(width: 58, alignment: .trailing)
                                }
                                Text(DashboardDemoData.pct(row.changePct))
                                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                                    .foregroundStyle(palette.change(row.changePct))
                                    .frame(width: 58, alignment: .trailing)
                                if row.last > 0 {
                                    Text(DashboardDemoData.price(row.high))
                                        .font(.system(size: 10, design: .monospaced))
                                        .foregroundStyle(palette.secondaryText)
                                        .frame(width: 64, alignment: .trailing)
                                    Text(DashboardDemoData.price(row.low))
                                        .font(.system(size: 10, design: .monospaced))
                                        .foregroundStyle(palette.secondaryText)
                                        .frame(width: 64, alignment: .trailing)
                                } else {
                                    Text("—")
                                        .font(.system(size: 10, design: .monospaced))
                                        .foregroundStyle(palette.mutedText)
                                        .frame(width: 64, alignment: .trailing)
                                    Text("—")
                                        .font(.system(size: 10, design: .monospaced))
                                        .foregroundStyle(palette.mutedText)
                                        .frame(width: 64, alignment: .trailing)
                                }
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 7)
                            .frame(maxWidth: .infinity, minHeight: 32, alignment: .leading)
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
        .overlay(Rectangle().stroke(palette.border, lineWidth: 1))
    }

    private var columnHeader: some View {
        HStack(spacing: 6) {
            Text("NAME")
                .frame(maxWidth: .infinity, alignment: .leading)
            Text("LAST").frame(width: 72, alignment: .trailing)
            Text("CHG").frame(width: 58, alignment: .trailing)
            Text("CHG%").frame(width: 58, alignment: .trailing)
            Text("HIGH").frame(width: 64, alignment: .trailing)
            Text("LOW").frame(width: 64, alignment: .trailing)
        }
        .font(.system(size: 9, weight: .bold, design: .monospaced))
        .foregroundStyle(palette.mutedText)
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(palette.canvas.opacity(0.55))
        .overlay(alignment: .bottom) {
            Rectangle().fill(palette.hairline).frame(height: 1)
        }
    }

    private var chartPane: some View {
        let tick = selected
        return VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                Rectangle()
                    .fill(palette.accent)
                    .frame(width: 3, height: 12)
                Text("CHART")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundStyle(palette.secondaryText)
                Text("选中看图 · 占位")
                    .font(.system(size: 10, weight: .medium, design: .monospaced))
                    .foregroundStyle(palette.mutedText)
                Spacer()
                if let tick {
                    Text(tick.symbol)
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundStyle(palette.primaryText)
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(palette.panelElevated)
            .overlay(alignment: .bottom) {
                Rectangle().fill(palette.hairline).frame(height: 1)
            }

            VStack(alignment: .leading, spacing: 12) {
                if let tick {
                    HStack(alignment: .firstTextBaseline, spacing: 10) {
                        Text(tick.symbol)
                            .font(.system(size: 22, weight: .bold, design: .monospaced))
                            .foregroundStyle(palette.primaryText)
                        Text(tick.name)
                            .font(.system(size: 12, design: .monospaced))
                            .foregroundStyle(palette.secondaryText)
                        Spacer()
                        if tick.last > 0 {
                            Text(DashboardDemoData.price(tick.last))
                                .font(.system(size: 18, weight: .bold, design: .monospaced))
                                .foregroundStyle(palette.primaryText)
                        }
                        Text(DashboardDemoData.pct(tick.changePct))
                            .font(.system(size: 16, weight: .bold, design: .monospaced))
                            .foregroundStyle(palette.change(tick.changePct))
                    }

                    if tick.last > 0 {
                        HStack(spacing: 16) {
                            meta("HIGH", DashboardDemoData.price(tick.high))
                            meta("LOW", DashboardDemoData.price(tick.low))
                            meta("CHG", signed(tick.changeAbs))
                        }
                    }

                    DemoSparkline(values: DemoSparkline.demoSeries(seed: tick.symbol), up: tick.changePct >= 0, palette: palette)
                        .frame(maxWidth: .infinity)
                        .frame(height: 160)
                        .padding(.vertical, 8)
                        .overlay(Rectangle().stroke(palette.border, lineWidth: 1))

                    Text("K 线 / 盘口后续接入 CTP；当前为演示占位。")
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundStyle(palette.mutedText)
                } else {
                    Spacer()
                    Text("在左侧面板点选合约查看图")
                        .font(.system(size: 12, design: .monospaced))
                        .foregroundStyle(palette.mutedText)
                        .frame(maxWidth: .infinity)
                    Spacer()
                }
                Spacer(minLength: 0)
            }
            .padding(12)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .background(palette.panel)
        .overlay(alignment: .leading) {
            Rectangle().fill(palette.border).frame(width: 1)
        }
    }

    private func meta(_ label: String, _ value: String) -> some View {
        HStack(spacing: 6) {
            Text(label)
                .font(.system(size: 9, weight: .bold, design: .monospaced))
                .foregroundStyle(palette.mutedText)
            Text(value)
                .font(.system(size: 11, design: .monospaced))
                .foregroundStyle(palette.secondaryText)
        }
    }

    private func signed(_ value: Double) -> String {
        let abs = DashboardDemoData.price(Swift.abs(value))
        if value > 0 { return "+\(abs)" }
        if value < 0 { return "-\(abs)" }
        return abs
    }
}

enum MarketsPanel: String, CaseIterable, Identifiable {
    case all
    case indices
    case fx
    case commodities
    case movers

    var id: String { rawValue }

    var title: String {
        switch self {
        case .all: return "全部"
        case .indices: return "指数"
        case .fx: return "外汇"
        case .commodities: return "商品"
        case .movers: return "涨跌"
        }
    }
}

private struct DemoSparkline: View {
    let values: [Double]
    let up: Bool
    let palette: TerminalPalette

    var body: some View {
        GeometryReader { geo in
            let minV = values.min() ?? 0
            let maxV = values.max() ?? 1
            let span = max(maxV - minV, 0.0001)
            Path { path in
                for (i, v) in values.enumerated() {
                    let x = geo.size.width * CGFloat(i) / CGFloat(max(values.count - 1, 1))
                    let y = geo.size.height * (1 - CGFloat((v - minV) / span))
                    if i == 0 { path.move(to: CGPoint(x: x, y: y)) }
                    else { path.addLine(to: CGPoint(x: x, y: y)) }
                }
            }
            .stroke(up ? palette.up : palette.down, lineWidth: 1.5)

            Path { path in
                for i in 1..<4 {
                    let y = geo.size.height * CGFloat(i) / 4
                    path.move(to: CGPoint(x: 0, y: y))
                    path.addLine(to: CGPoint(x: geo.size.width, y: y))
                }
            }
            .stroke(palette.hairline, lineWidth: 1)
        }
        .padding(8)
        .background(palette.canvas)
    }

    static func demoSeries(seed: String) -> [Double] {
        var rng = seed.unicodeScalars.reduce(UInt64(0)) { $0 &+ UInt64($1.value) }
        func next() -> Double {
            rng = rng &* 6364136223846793005 &+ 1
            return Double(rng % 1000) / 1000
        }
        var v = 50.0 + next() * 10
        return (0..<48).map { _ in
            v += (next() - 0.48) * 3
            return v
        }
    }
}

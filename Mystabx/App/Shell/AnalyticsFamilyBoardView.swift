//
//  AnalyticsFamilyBoardView.swift
//  mystabx
//
//  P7 分析族：期权曲面 / 筛选器 / 关系图 / 估值 / 地缘 — 子导航演示壳。
//  3D 曲面简化为静态热力示意。中文 · 降刺眼 · 未接真实分析引擎。
//

import SwiftUI

enum AnalyticsDesk: String, CaseIterable, Identifiable {
    case surface
    case screener
    case graph
    case valuation
    case geopolitics

    var id: String { rawValue }

    var title: String {
        switch self {
        case .surface: return "期权曲面"
        case .screener: return "筛选器"
        case .graph: return "关系图"
        case .valuation: return "估值"
        case .geopolitics: return "地缘"
        }
    }

    var english: String {
        switch self {
        case .surface: return "SURFACE"
        case .screener: return "SCREENER"
        case .graph: return "GRAPH"
        case .valuation: return "VALUATION"
        case .geopolitics: return "GEOPOLITICS"
        }
    }
}

struct AnalyticsFamilyBoardView: View {
    let palette: TerminalPalette
    @State private var desk: AnalyticsDesk = .surface

    var body: some View {
        VStack(spacing: 0) {
            header
            subNav
            Group {
                switch desk {
                case .surface: SurfacePane(palette: palette)
                case .screener: ScreenerPane(palette: palette)
                case .graph: RelationGraphPane(palette: palette)
                case .valuation: ValuationPane(palette: palette)
                case .geopolitics: GeopoliticsPane(palette: palette)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background(palette.canvas)
    }

    private var header: some View {
        HStack(spacing: 10) {
            Text("ANALYTICS")
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .foregroundStyle(palette.accent)
            Text("分析族")
                .font(.system(size: 12, weight: .semibold, design: .monospaced))
                .foregroundStyle(palette.primaryText)
            Text(desk.english)
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .foregroundStyle(palette.secondaryText)
            Text("· \(desk.title) 演示壳")
                .font(.system(size: 10, design: .monospaced))
                .foregroundStyle(palette.mutedText)
            Spacer()
            Text("DEMO")
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .foregroundStyle(palette.mutedText)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(palette.panel)
        .overlay(alignment: .bottom) {
            Rectangle().fill(palette.border).frame(height: 1)
        }
    }

    private var subNav: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(AnalyticsDesk.allCases) { item in
                    Button {
                        desk = item
                    } label: {
                        Text(item.title)
                            .font(.system(size: 11, weight: .bold, design: .monospaced))
                            .foregroundStyle(desk == item ? palette.accent : palette.secondaryText)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .frame(minHeight: 30)
                            .background(desk == item ? palette.accentSoft : palette.panelElevated)
                            .overlay(Rectangle().stroke(desk == item ? palette.accent.opacity(0.75) : palette.border, lineWidth: 1))
                            .overlay(alignment: .bottom) {
                                Rectangle()
                                    .fill(desk == item ? palette.accent : Color.clear)
                                    .frame(height: 2)
                            }
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
        }
        .background(palette.panel)
        .overlay(alignment: .bottom) {
            Rectangle().fill(palette.border).frame(height: 1)
        }
    }
}

// MARK: - Shared

private func aSection(_ title: String, _ subtitle: String, palette: TerminalPalette) -> some View {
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

// MARK: - Surface (static 3D schematic → heatmap)

private struct SurfacePane: View {
    let palette: TerminalPalette
    @State private var tenor = "1M"
    @State private var measure = "IV"

    private let tenors = ["1W", "1M", "3M", "6M"]
    private let measures = ["IV", "Skew", "RR"]

    var body: some View {
        GeometryReader { geo in
            let wide = geo.size.width >= 900
            VStack(spacing: 0) {
                HStack(spacing: 6) {
                    Text("期限")
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundStyle(palette.mutedText)
                    ForEach(tenors, id: \.self) { t in
                        chip(t, active: tenor == t) { tenor = t }
                    }
                    Text("度量")
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundStyle(palette.mutedText)
                        .padding(.leading, 8)
                    ForEach(measures, id: \.self) { m in
                        chip(m, active: measure == m) { measure = m }
                    }
                    Spacer()
                    Text("静态热力示意 · 非 3D 引擎")
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundStyle(palette.mutedText)
                }
                .padding(10)
                .background(palette.panel)
                .overlay(alignment: .bottom) { Rectangle().fill(palette.border).frame(height: 1) }

                if wide {
                    HStack(spacing: 8) {
                        heatGrid.frame(maxWidth: .infinity, maxHeight: .infinity)
                        surfaceSide.frame(width: max(220, geo.size.width * 0.26))
                    }
                    .padding(8)
                } else {
                    VStack(spacing: 8) {
                        heatGrid.frame(height: max(200, geo.size.height * 0.5))
                        surfaceSide.frame(maxHeight: .infinity)
                    }
                    .padding(8)
                }
            }
        }
    }

    private var heatGrid: some View {
        VStack(spacing: 0) {
            aSection("SURFACE", "IV 热力 · \(tenor) · \(measure)", palette: palette)
            GeometryReader { geo in
                let cols = 8
                let rows = 6
                let gap: CGFloat = 3
                let cellW = (geo.size.width - gap * CGFloat(cols - 1)) / CGFloat(cols)
                let cellH = (geo.size.height - gap * CGFloat(rows - 1)) / CGFloat(rows)
                VStack(spacing: gap) {
                    ForEach(0..<rows, id: \.self) { r in
                        HStack(spacing: gap) {
                            ForEach(0..<cols, id: \.self) { c in
                                let v = DemoAnalyticsData.ivCell(row: r, col: c, seed: tenor + measure)
                                RoundedRectangle(cornerRadius: 0)
                                    .fill(heat(v))
                                    .frame(width: cellW, height: cellH)
                                    .overlay(
                                        Text(String(format: "%.0f", v * 100))
                                            .font(.system(size: 9, design: .monospaced))
                                            .foregroundStyle(palette.primaryText.opacity(0.85))
                                    )
                            }
                        }
                    }
                }
            }
            .padding(8)
            HStack {
                Text("Strike →")
                    .font(.system(size: 9, design: .monospaced))
                    .foregroundStyle(palette.mutedText)
                Spacer()
                Text("↑ Moneyness / Delta 轴为示意")
                    .font(.system(size: 9, design: .monospaced))
                    .foregroundStyle(palette.mutedText)
            }
            .padding(.horizontal, 10)
            .padding(.bottom, 8)
        }
        .background(palette.panel)
        .overlay(Rectangle().stroke(palette.border, lineWidth: 1))
    }

    private var surfaceSide: some View {
        VStack(spacing: 0) {
            aSection("SLICE", "切片摘要", palette: palette)
            VStack(alignment: .leading, spacing: 10) {
                kv("ATM IV", String(format: "%.1f%%", DemoAnalyticsData.atmIV(tenor) * 100))
                kv("25Δ RR", String(format: "%+.1f", DemoAnalyticsData.rr(tenor)))
                kv("25Δ Fly", String(format: "%.1f", DemoAnalyticsData.fly(tenor)))
                kv("期限", tenor)
                kv("度量", measure)
                Spacer(minLength: 0)
                Text("后续可接曲面服务；当前为静态示意网格。")
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundStyle(palette.mutedText)
            }
            .padding(12)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .background(palette.panel)
        .overlay(Rectangle().stroke(palette.border, lineWidth: 1))
    }

    private func heat(_ v: Double) -> Color {
        let t = min(max((v - 0.12) / 0.28, 0), 1)
        if t >= 0.5 {
            return palette.up.opacity(0.18 + (t - 0.5) * 0.9)
        }
        return palette.down.opacity(0.18 + (0.5 - t) * 0.9)
    }

    private func chip(_ title: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .foregroundStyle(active ? palette.accent : palette.secondaryText)
                .padding(.horizontal, 8)
                .padding(.vertical, 5)
                .frame(minHeight: 26)
                .background(active ? palette.accentSoft : palette.panelElevated)
                .overlay(Rectangle().stroke(active ? palette.accent.opacity(0.7) : palette.border, lineWidth: 1))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func kv(_ k: String, _ v: String) -> some View {
        HStack {
            Text(k).font(.system(size: 11, design: .monospaced)).foregroundStyle(palette.secondaryText)
            Spacer()
            Text(v).font(.system(size: 12, weight: .bold, design: .monospaced)).foregroundStyle(palette.primaryText)
        }
    }
}

// MARK: - Screener

private struct ScreenerPane: View {
    let palette: TerminalPalette
    @State private var universe = "股指"
    @State private var sortKey = "涨跌%"
    @State private var minVol = false

    private let universes = ["股指", "黑色", "有色", "能化", "全部"]
    private var rows: [DemoScreenRow] {
        DemoAnalyticsData.screener.filter { universe == "全部" || $0.bucket == universe }
            .sorted {
                switch sortKey {
                case "成交额": return $0.turnover > $1.turnover
                case "波动": return $0.vol > $1.vol
                default: return $0.chg > $1.chg
                }
            }
            .filter { !minVol || $0.vol >= 0.18 }
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 6) {
                Text("宇宙")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundStyle(palette.mutedText)
                ForEach(universes, id: \.self) { u in
                    Button {
                        universe = u
                    } label: {
                        Text(u)
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundStyle(universe == u ? palette.accent : palette.secondaryText)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 5)
                            .frame(minHeight: 26)
                            .background(universe == u ? palette.accentSoft : palette.panelElevated)
                            .overlay(Rectangle().stroke(universe == u ? palette.accent.opacity(0.7) : palette.border, lineWidth: 1))
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
                Text("排序")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundStyle(palette.mutedText)
                    .padding(.leading, 8)
                ForEach(["涨跌%", "成交额", "波动"], id: \.self) { k in
                    Button {
                        sortKey = k
                    } label: {
                        Text(k)
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundStyle(sortKey == k ? palette.accent : palette.secondaryText)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 5)
                            .frame(minHeight: 26)
                            .background(sortKey == k ? palette.accentSoft : palette.panelElevated)
                            .overlay(Rectangle().stroke(sortKey == k ? palette.accent.opacity(0.7) : palette.border, lineWidth: 1))
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
                Spacer()
                Toggle(isOn: $minVol) {
                    Text("波动≥18%")
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundStyle(palette.secondaryText)
                }
                .toggleStyle(.checkbox)
            }
            .padding(10)
            .background(palette.panel)
            .overlay(alignment: .bottom) { Rectangle().fill(palette.border).frame(height: 1) }

            aSection("SCREEN", "筛选结果 · \(rows.count)", palette: palette)

            HStack(spacing: 8) {
                Text("合约").frame(maxWidth: .infinity, alignment: .leading)
                Text("板块").frame(width: 48)
                Text("最新").frame(width: 72, alignment: .trailing)
                Text("涨跌%").frame(width: 56, alignment: .trailing)
                Text("波动").frame(width: 48, alignment: .trailing)
                Text("成交额").frame(width: 72, alignment: .trailing)
            }
            .font(.system(size: 9, weight: .bold, design: .monospaced))
            .foregroundStyle(palette.mutedText)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(palette.canvas.opacity(0.55))

            ScrollView {
                VStack(spacing: 0) {
                    ForEach(rows) { r in
                        HStack(spacing: 8) {
                            Text(r.symbol).frame(maxWidth: .infinity, alignment: .leading)
                            Text(r.bucket).frame(width: 48).foregroundStyle(palette.secondaryText)
                            Text(DashboardDemoData.price(r.last)).frame(width: 72, alignment: .trailing)
                            Text(DashboardDemoData.pct(r.chg))
                                .foregroundStyle(palette.change(r.chg))
                                .frame(width: 56, alignment: .trailing)
                            Text(String(format: "%.0f%%", r.vol * 100)).frame(width: 48, alignment: .trailing)
                            Text(r.turnoverLabel).frame(width: 72, alignment: .trailing)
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
            .background(palette.panel)
        }
    }
}

// MARK: - Relation graph

private struct RelationGraphPane: View {
    let palette: TerminalPalette
    @State private var focus = "IF"

    private let nodes: [(id: String, label: String, x: CGFloat, y: CGFloat)] = [
        ("IF", "IF", 0.50, 0.45),
        ("IC", "IC", 0.28, 0.28),
        ("IH", "IH", 0.72, 0.28),
        ("RB", "螺纹", 0.22, 0.68),
        ("I", "铁矿", 0.40, 0.78),
        ("CU", "铜", 0.78, 0.70),
        ("AU", "黄金", 0.62, 0.78),
    ]

    private let edges: [(String, String, Double)] = [
        ("IF", "IC", 0.82), ("IF", "IH", 0.88), ("IC", "IH", 0.74),
        ("RB", "I", 0.71), ("IF", "RB", 0.32), ("CU", "AU", 0.41),
        ("IF", "CU", 0.28), ("AU", "IH", 0.22),
    ]

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                aSection("NETWORK", "品种关系图 · 相关示意", palette: palette)
                Spacer(minLength: 0)
            }
            GeometryReader { geo in
                ZStack {
                    Path { path in
                        for e in edges {
                            guard let a = nodes.first(where: { $0.id == e.0 }),
                                  let b = nodes.first(where: { $0.id == e.1 }) else { continue }
                            path.move(to: CGPoint(x: geo.size.width * a.x, y: geo.size.height * a.y))
                            path.addLine(to: CGPoint(x: geo.size.width * b.x, y: geo.size.height * b.y))
                        }
                    }
                    .stroke(palette.border, lineWidth: 1)

                    ForEach(nodes, id: \.id) { n in
                        let active = focus == n.id
                        Button {
                            focus = n.id
                        } label: {
                            Text(n.label)
                                .font(.system(size: 11, weight: .bold, design: .monospaced))
                                .foregroundStyle(active ? palette.accent : palette.primaryText)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 8)
                                .frame(minWidth: 52, minHeight: 36)
                                .background(active ? palette.accentSoft : palette.panelElevated)
                                .overlay(Rectangle().stroke(active ? palette.accent : palette.border, lineWidth: 1))
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .position(x: geo.size.width * n.x, y: geo.size.height * n.y)
                    }
                }
                .background(palette.canvas)
            }
            HStack {
                Text("焦点：\(focus) · 边权为演示相关，非实盘估计")
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundStyle(palette.secondaryText)
                Spacer()
                Text(neighborSummary)
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundStyle(palette.mutedText)
            }
            .padding(10)
            .background(palette.panel)
            .overlay(alignment: .top) { Rectangle().fill(palette.border).frame(height: 1) }
        }
    }

    private var neighborSummary: String {
        let ns = edges.compactMap { e -> String? in
            if e.0 == focus { return "\(e.1) \(String(format: "%.2f", e.2))" }
            if e.1 == focus { return "\(e.0) \(String(format: "%.2f", e.2))" }
            return nil
        }
        return ns.isEmpty ? "无邻边" : "邻接 " + ns.joined(separator: " · ")
    }
}

// MARK: - Valuation

private struct ValuationPane: View {
    let palette: TerminalPalette
    @State private var name = "IF2603"

    private let names = ["IF2603", "IC2603", "rb2705", "cu2603"]

    var body: some View {
        let m = DemoAnalyticsData.valuation(name)
        return VStack(spacing: 0) {
            HStack(spacing: 6) {
                Text("标的")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundStyle(palette.mutedText)
                ForEach(names, id: \.self) { n in
                    Button {
                        name = n
                    } label: {
                        Text(n)
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundStyle(name == n ? palette.accent : palette.secondaryText)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 5)
                            .frame(minHeight: 26)
                            .background(name == n ? palette.accentSoft : palette.panelElevated)
                            .overlay(Rectangle().stroke(name == n ? palette.accent.opacity(0.7) : palette.border, lineWidth: 1))
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
                Spacer()
            }
            .padding(10)
            .background(palette.panel)
            .overlay(alignment: .bottom) { Rectangle().fill(palette.border).frame(height: 1) }

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 160), spacing: 8)], spacing: 8) {
                card("现价", DashboardDemoData.price(m.last))
                card("模型价", DashboardDemoData.price(m.fair))
                card("升贴水", DashboardDemoData.pct(m.basisPct))
                card("隐含分红/持有", String(format: "%.2f%%", m.carry * 100))
                card("PE 代理", String(format: "%.1fx", m.pe))
                card("评分", m.score)
            }
            .padding(12)

            VStack(alignment: .leading, spacing: 8) {
                aSection("NOTE", "估值说明", palette: palette)
                Text(m.note)
                    .font(.system(size: 12))
                    .foregroundStyle(palette.secondaryText)
                    .padding(12)
                Text("演示估值卡 · 非投研结论；缺数据不编造基本面权威。")
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundStyle(palette.mutedText)
                    .padding(.horizontal, 12)
                    .padding(.bottom, 12)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(palette.panel)
        }
    }

    private func card(_ k: String, _ v: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(k)
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .foregroundStyle(palette.mutedText)
            Text(v)
                .font(.system(size: 16, weight: .bold, design: .monospaced))
                .foregroundStyle(palette.primaryText)
        }
        .padding(12)
        .frame(maxWidth: .infinity, minHeight: 72, alignment: .leading)
        .background(palette.panelElevated)
        .overlay(Rectangle().stroke(palette.border, lineWidth: 1))
    }
}

// MARK: - Geopolitics

private struct GeopoliticsPane: View {
    let palette: TerminalPalette
    @State private var region = "亚太"

    private let regions = ["亚太", "中东", "欧美", "全球"]

    private var events: [DemoGeoEvent] {
        DemoAnalyticsData.geo.filter { region == "全球" || $0.region == region }
    }

    var body: some View {
        GeometryReader { geo in
            let wide = geo.size.width >= 920
            VStack(spacing: 0) {
                HStack(spacing: 6) {
                    Text("区域")
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundStyle(palette.mutedText)
                    ForEach(regions, id: \.self) { r in
                        Button {
                            region = r
                        } label: {
                            Text(r)
                                .font(.system(size: 10, weight: .bold, design: .monospaced))
                                .foregroundStyle(region == r ? palette.accent : palette.secondaryText)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 5)
                                .frame(minHeight: 26)
                                .background(region == r ? palette.accentSoft : palette.panelElevated)
                                .overlay(Rectangle().stroke(region == r ? palette.accent.opacity(0.7) : palette.border, lineWidth: 1))
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                    Spacer()
                    Text("风险指数 \(DemoAnalyticsData.geoRisk(region))")
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundStyle(palette.primaryText)
                }
                .padding(10)
                .background(palette.panel)
                .overlay(alignment: .bottom) { Rectangle().fill(palette.border).frame(height: 1) }

                if wide {
                    HStack(spacing: 0) {
                        mapSchematic.frame(width: max(280, geo.size.width * 0.38))
                        eventList.frame(maxWidth: .infinity, maxHeight: .infinity)
                    }
                } else {
                    VStack(spacing: 0) {
                        mapSchematic.frame(height: 160)
                        eventList.frame(maxHeight: .infinity)
                    }
                }
            }
        }
    }

    private var mapSchematic: some View {
        VStack(spacing: 0) {
            aSection("MAP", "区域示意", palette: palette)
            GeometryReader { geo in
                ZStack {
                    Rectangle().fill(palette.canvas)
                    ForEach(DemoAnalyticsData.mapBlocks(region), id: \.0) { block in
                        let cx = geo.size.width * block.1.x
                        let cy = geo.size.height * block.1.y
                        let w = geo.size.width * block.3
                        let h = geo.size.height * block.4
                        RoundedRectangle(cornerRadius: 0)
                            .fill(palette.accent.opacity(block.2))
                            .overlay(Rectangle().stroke(palette.border, lineWidth: 1))
                            .frame(width: w, height: h)
                            .position(x: cx, y: cy)
                        Text(block.0)
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundStyle(palette.primaryText)
                            .position(x: cx, y: cy)
                    }
                }
            }
            .padding(10)
            Text("示意区块 · 非地理底图")
                .font(.system(size: 10, design: .monospaced))
                .foregroundStyle(palette.mutedText)
                .padding(.bottom, 8)
        }
        .background(palette.panel)
        .overlay(alignment: .trailing) { Rectangle().fill(palette.border).frame(width: 1) }
    }

    private var eventList: some View {
        VStack(spacing: 0) {
            aSection("EVENTS", "事件 / 影响", palette: palette)
            ScrollView {
                VStack(spacing: 0) {
                    ForEach(events) { e in
                        VStack(alignment: .leading, spacing: 6) {
                            HStack(spacing: 8) {
                                Text(e.time)
                                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                                    .foregroundStyle(palette.mutedText)
                                Text(e.region)
                                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                                    .foregroundStyle(palette.accent)
                                Text(e.severity)
                                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                                    .foregroundStyle(e.severity == "高" ? palette.up : palette.secondaryText)
                                Spacer()
                                Text(e.asset)
                                    .font(.system(size: 10, design: .monospaced))
                                    .foregroundStyle(palette.mutedText)
                            }
                            Text(e.headline)
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(palette.primaryText)
                            Text(e.impact)
                                .font(.system(size: 11))
                                .foregroundStyle(palette.secondaryText)
                        }
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        Divider().overlay(palette.hairline)
                    }
                }
            }
            .background(palette.panel)
        }
    }
}

// MARK: - Demo data

private struct DemoScreenRow: Identifiable {
    var id: String { symbol }
    var symbol: String
    var bucket: String
    var last: Double
    var chg: Double
    var vol: Double
    var turnover: Double
    var turnoverLabel: String
}

private struct DemoGeoEvent: Identifiable {
    var id: String { "\(time)-\(headline)" }
    var time: String
    var region: String
    var severity: String
    var asset: String
    var headline: String
    var impact: String
}

private enum DemoAnalyticsData {
    static func ivCell(row: Int, col: Int, seed: String) -> Double {
        var rng = seed.unicodeScalars.reduce(UInt64(UInt64(row * 17 + col))) { $0 &+ UInt64($1.value) }
        rng = rng &* 6364136223846793005 &+ 1
        let base = 0.14 + Double(abs(row - 2)) * 0.025 + Double(abs(col - 3)) * 0.01
        return base + Double(rng % 40) / 1000
    }

    static func atmIV(_ tenor: String) -> Double {
        switch tenor {
        case "1W": return 0.16
        case "1M": return 0.18
        case "3M": return 0.20
        default: return 0.21
        }
    }

    static func rr(_ tenor: String) -> Double { tenor == "1W" ? -1.2 : -0.8 }
    static func fly(_ tenor: String) -> Double { tenor == "6M" ? 1.4 : 1.1 }

    static let screener: [DemoScreenRow] = [
        .init(symbol: "IF2603", bucket: "股指", last: 4128.6, chg: 0.42, vol: 0.19, turnover: 186, turnoverLabel: "186亿"),
        .init(symbol: "IC2603", bucket: "股指", last: 5821.4, chg: 0.71, vol: 0.24, turnover: 92, turnoverLabel: "92亿"),
        .init(symbol: "IH2603", bucket: "股指", last: 2684.2, chg: -0.18, vol: 0.15, turnover: 54, turnoverLabel: "54亿"),
        .init(symbol: "rb2705", bucket: "黑色", last: 3482, chg: 1.24, vol: 0.28, turnover: 210, turnoverLabel: "210亿"),
        .init(symbol: "i2705", bucket: "黑色", last: 812.5, chg: 0.86, vol: 0.26, turnover: 88, turnoverLabel: "88亿"),
        .init(symbol: "cu2603", bucket: "有色", last: 76840, chg: 0.37, vol: 0.17, turnover: 76, turnoverLabel: "76亿"),
        .init(symbol: "sc2603", bucket: "能化", last: 548.7, chg: -0.48, vol: 0.31, turnover: 41, turnoverLabel: "41亿"),
        .init(symbol: "TA605", bucket: "能化", last: 5288, chg: -0.92, vol: 0.22, turnover: 63, turnoverLabel: "63亿"),
    ]

    static func valuation(_ symbol: String) -> (last: Double, fair: Double, basisPct: Double, carry: Double, pe: Double, score: String, note: String) {
        switch symbol {
        case "IC2603":
            return (5821.4, 5790, 0.54, 0.012, 22.4, "中性偏多", "中证500 基差收敛中；模型价略低，事件溢价未计入。")
        case "rb2705":
            return (3482, 3450, 0.93, 0.008, 0, "偏多", "成材季节性与库存去化支撑；估值以基差/利润代理。")
        case "cu2603":
            return (76840, 77100, -0.34, 0.015, 0, "中性", "宏观利率与库存博弈；模型偏贵需观察仓单。")
        default:
            return (4128.6, 4110, 0.45, 0.014, 18.6, "中性", "沪深300 升水温和；分红与利率假设为演示常量。")
        }
    }

    static let geo: [DemoGeoEvent] = [
        .init(time: "14:10", region: "中东", severity: "高", asset: "原油", headline: "航运通道扰动升温", impact: "能源波动放大；SC/燃油关注度上升。演示事件。"),
        .init(time: "11:40", region: "亚太", severity: "中", asset: "股指", headline: "区域贸易磋商进展", impact: "风险偏好边际改善，股指夜盘情绪中性偏多。"),
        .init(time: "09:20", region: "欧美", severity: "中", asset: "贵金属", headline: "利率路径预期摇摆", impact: "黄金敏感；美元波动外溢至商品。"),
        .init(time: "08:05", region: "亚太", severity: "低", asset: "航运", headline: "港口周转改善", impact: "软商品/航运情绪跟涨有限。"),
        .init(time: "03:30", region: "欧美", severity: "高", asset: "利率", headline: "央行官员讲话偏鹰", impact: "美债收益率上行风险；成长风格承压示意。"),
    ]

    static func geoRisk(_ region: String) -> String {
        switch region {
        case "中东": return "72"
        case "欧美": return "58"
        case "亚太": return "41"
        default: return "55"
        }
    }

    /// (label, centerUnit, opacity, widthUnit, heightUnit) — unit coords in 0…1.
    static func mapBlocks(_ region: String) -> [(String, CGPoint, Double, CGFloat, CGFloat)] {
        switch region {
        case "中东":
            return [("海湾", CGPoint(x: 0.55, y: 0.45), 0.35, 0.42, 0.40), ("红海", CGPoint(x: 0.28, y: 0.70), 0.28, 0.30, 0.28)]
        case "欧美":
            return [("美东", CGPoint(x: 0.30, y: 0.42), 0.22, 0.36, 0.36), ("西欧", CGPoint(x: 0.70, y: 0.50), 0.25, 0.32, 0.38)]
        case "亚太":
            return [("东亚", CGPoint(x: 0.62, y: 0.38), 0.30, 0.38, 0.36), ("东盟", CGPoint(x: 0.48, y: 0.72), 0.22, 0.34, 0.28)]
        default:
            return [
                ("亚太", CGPoint(x: 0.70, y: 0.35), 0.22, 0.28, 0.28),
                ("欧美", CGPoint(x: 0.28, y: 0.38), 0.20, 0.28, 0.28),
                ("中东", CGPoint(x: 0.50, y: 0.72), 0.28, 0.26, 0.24),
            ]
        }
    }
}

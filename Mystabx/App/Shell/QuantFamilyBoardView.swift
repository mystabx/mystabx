//
//  QuantFamilyBoardView.swift
//  mystabx
//
//  P6 量化族：回测 / 策略 / 节点 / 代码 / 量化实验室 / QuantLib
//  可切换壳 + 演示交互；节点图简化。中文 · 降刺眼 · 未接引擎。
//

import SwiftUI

enum QuantDesk: String, CaseIterable, Identifiable {
    case backtest
    case algo
    case nodes
    case code
    case quantLab
    case quantlib

    var id: String { rawValue }

    var title: String {
        switch self {
        case .backtest: return "回测"
        case .algo: return "策略"
        case .nodes: return "节点"
        case .code: return "代码"
        case .quantLab: return "量化实验室"
        case .quantlib: return "QuantLib"
        }
    }

    var english: String {
        switch self {
        case .backtest: return "BACKTEST"
        case .algo: return "ALGO"
        case .nodes: return "NODES"
        case .code: return "CODE"
        case .quantLab: return "QUANT LAB"
        case .quantlib: return "QUANTLIB"
        }
    }

    var blurb: String {
        switch self {
        case .backtest: return "单品种 / 篮子演示回测 · 非实盘引擎"
        case .algo: return "策略清单与参数 · 本地演示开关"
        case .nodes: return "简化节点图 · 选中看属性"
        case .code: return "等宽编辑器 + 运行控制台演示"
        case .quantLab: return "因子 / 训练 / 回测 / 风险工作流演示"
        case .quantlib: return "定价工具占位 · 未链真实 QuantLib"
        }
    }

    init?(module: DashboardModule) {
        switch module {
        case .backtest: self = .backtest
        case .algo: self = .algo
        case .nodes: self = .nodes
        case .code: self = .code
        case .quantLab: self = .quantLab
        case .quantlib: self = .quantlib
        default: return nil
        }
    }
}

struct QuantFamilyBoardView: View {
    let desk: QuantDesk
    let palette: TerminalPalette

    var body: some View {
        VStack(spacing: 0) {
            header
            Group {
                switch desk {
                case .backtest: BacktestDeskPane(palette: palette)
                case .algo: AlgoDeskPane(palette: palette)
                case .nodes: NodesDeskPane(palette: palette)
                case .code: CodeDeskPane(palette: palette)
                case .quantLab: QuantLabDeskPane(palette: palette)
                case .quantlib: QuantLibDeskPane(palette: palette)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background(palette.canvas)
    }

    private var header: some View {
        HStack(spacing: 10) {
            Text(desk.english)
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .foregroundStyle(palette.accent)
            Text(desk.title)
                .font(.system(size: 12, weight: .semibold, design: .monospaced))
                .foregroundStyle(palette.primaryText)
            Text(desk.blurb)
                .font(.system(size: 10, design: .monospaced))
                .foregroundStyle(palette.mutedText)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Spacer()
            Text("DEMO")
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .foregroundStyle(palette.mutedText)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 9)
        .background(palette.panel)
        .overlay(alignment: .bottom) {
            Rectangle().fill(palette.border).frame(height: 1)
        }
    }
}

// MARK: - Shared chrome

private func quantSection(_ title: String, _ subtitle: String, palette: TerminalPalette) -> some View {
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

private func quantChip(_ title: String, active: Bool, palette: TerminalPalette, action: @escaping () -> Void) -> some View {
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

private func quantButton(_ title: String, palette: TerminalPalette, filled: Bool = true, action: @escaping () -> Void) -> some View {
    Button(action: action) {
        Text(title)
            .font(.system(size: 11, weight: .bold, design: .monospaced))
            .foregroundStyle(filled ? palette.primaryText : palette.accent)
            .padding(.horizontal, 12)
            .frame(minHeight: 30)
            .background(filled ? palette.accentSoft : Color.clear)
            .overlay(Rectangle().stroke(palette.accent.opacity(0.75), lineWidth: 1))
            .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
}

// MARK: - Backtest

private struct BacktestDeskPane: View {
    let palette: TerminalPalette
    @State private var symbol = "IF2603"
    @State private var window = "1Y"
    @State private var running = false
    @State private var hasResult = true

    private let symbols = ["IF2603", "IC2603", "rb2705", "i2705", "cu2603"]
    private let windows = ["3M", "6M", "1Y", "3Y"]

    var body: some View {
        GeometryReader { geo in
            let wide = geo.size.width >= 900
            VStack(spacing: 0) {
                HStack(spacing: 8) {
                    Text("合约")
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundStyle(palette.mutedText)
                    ForEach(symbols, id: \.self) { s in
                        quantChip(s, active: symbol == s, palette: palette) { symbol = s }
                    }
                    Text("窗口")
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundStyle(palette.mutedText)
                        .padding(.leading, 6)
                    ForEach(windows, id: \.self) { w in
                        quantChip(w, active: window == w, palette: palette) { window = w }
                    }
                    Spacer()
                    quantButton(running ? "运行中…" : "运行回测", palette: palette) {
                        running = true
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) {
                            running = false
                            hasResult = true
                        }
                    }
                    .disabled(running)
                }
                .padding(10)
                .background(palette.panel)
                .overlay(alignment: .bottom) { Rectangle().fill(palette.border).frame(height: 1) }

                if wide {
                    HStack(spacing: 8) {
                        equityPane.frame(maxWidth: .infinity, maxHeight: .infinity)
                        metricsPane.frame(width: max(240, geo.size.width * 0.28))
                    }
                    .padding(8)
                } else {
                    VStack(spacing: 8) {
                        equityPane.frame(height: max(180, geo.size.height * 0.42))
                        metricsPane.frame(maxHeight: .infinity)
                    }
                    .padding(8)
                }
            }
        }
    }

    private var equityPane: some View {
        VStack(spacing: 0) {
            quantSection("EQUITY", "净值曲线 · \(symbol) · \(window)", palette: palette)
            DemoLineChart(values: DemoQuantData.equity(seed: symbol + window), palette: palette)
                .padding(8)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            Text(hasResult ? "演示曲线 · 未调用回测引擎" : "点击运行回测")
                .font(.system(size: 10, design: .monospaced))
                .foregroundStyle(palette.mutedText)
                .padding(.bottom, 8)
        }
        .background(palette.panel)
        .overlay(Rectangle().stroke(palette.border, lineWidth: 1))
    }

    private var metricsPane: some View {
        VStack(spacing: 0) {
            quantSection("METRICS", "绩效摘要", palette: palette)
            VStack(alignment: .leading, spacing: 10) {
                metric("总收益", "+18.4%", palette.up)
                metric("年化", "+12.1%", palette.up)
                metric("最大回撤", "-7.8%", palette.down)
                metric("Sharpe", "1.42", palette.primaryText)
                metric("成交笔数", "186", palette.secondaryText)
                metric("胜率", "54.2%", palette.secondaryText)
                Spacer(minLength: 0)
                Text("缺数据不编造成交权威；指标为演示常量。")
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundStyle(palette.mutedText)
            }
            .padding(12)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .background(palette.panel)
        .overlay(Rectangle().stroke(palette.border, lineWidth: 1))
    }

    private func metric(_ k: String, _ v: String, _ c: Color) -> some View {
        HStack {
            Text(k)
                .font(.system(size: 11, design: .monospaced))
                .foregroundStyle(palette.secondaryText)
            Spacer()
            Text(v)
                .font(.system(size: 12, weight: .bold, design: .monospaced))
                .foregroundStyle(c)
        }
    }
}

// MARK: - Algo / Strategy

private struct AlgoDeskPane: View {
    let palette: TerminalPalette
    @State private var strategies = DemoQuantData.strategies
    @State private var selectedID: String = DemoQuantData.strategies[0].id

    private var selected: DemoStrategy? {
        strategies.first { $0.id == selectedID }
    }

    var body: some View {
        GeometryReader { geo in
            let wide = geo.size.width >= 880
            Group {
                if wide {
                    HStack(spacing: 0) {
                        listPane.frame(width: max(240, geo.size.width * 0.34))
                        detailPane.frame(maxWidth: .infinity, maxHeight: .infinity)
                    }
                } else {
                    VStack(spacing: 0) {
                        listPane.frame(height: max(160, geo.size.height * 0.4))
                        detailPane.frame(maxHeight: .infinity)
                    }
                }
            }
        }
    }

    private var listPane: some View {
        VStack(spacing: 0) {
            quantSection("STRATEGIES", "策略清单", palette: palette)
            ScrollView {
                VStack(spacing: 0) {
                    ForEach(strategies) { s in
                        Button {
                            selectedID = s.id
                        } label: {
                            HStack(spacing: 8) {
                                Circle()
                                    .fill(s.enabled ? palette.live : palette.mutedText)
                                    .frame(width: 7, height: 7)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(s.name)
                                        .font(.system(size: 12, weight: .semibold, design: .monospaced))
                                        .foregroundStyle(palette.primaryText)
                                    Text(s.tag)
                                        .font(.system(size: 10, design: .monospaced))
                                        .foregroundStyle(palette.mutedText)
                                }
                                Spacer()
                                Text(s.enabled ? "开" : "关")
                                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                                    .foregroundStyle(s.enabled ? palette.live : palette.mutedText)
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 10)
                            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                            .background(selectedID == s.id ? palette.accentSoft : Color.clear)
                            .overlay(alignment: .leading) {
                                Rectangle()
                                    .fill(selectedID == s.id ? palette.accent : Color.clear)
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
        .overlay(alignment: .trailing) { Rectangle().fill(palette.border).frame(width: 1) }
    }

    private var detailPane: some View {
        VStack(spacing: 0) {
            quantSection("PARAMS", "参数 · 演示交互", palette: palette)
            if let s = selected, let idx = strategies.firstIndex(where: { $0.id == s.id }) {
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text(s.name)
                            .font(.system(size: 15, weight: .bold, design: .monospaced))
                            .foregroundStyle(palette.primaryText)
                        Spacer()
                        Toggle(isOn: Binding(
                            get: { strategies[idx].enabled },
                            set: { strategies[idx].enabled = $0 }
                        )) {
                            Text(strategies[idx].enabled ? "已启用" : "已停用")
                                .font(.system(size: 11, weight: .bold, design: .monospaced))
                                .foregroundStyle(palette.secondaryText)
                        }
                        .toggleStyle(.switch)
                        .labelsHidden()
                        Text(strategies[idx].enabled ? "已启用" : "已停用")
                            .font(.system(size: 11, weight: .bold, design: .monospaced))
                            .foregroundStyle(strategies[idx].enabled ? palette.live : palette.mutedText)
                    }

                    paramRow("品种", s.symbol)
                    paramRow("周期", s.bar)
                    HStack {
                        Text("仓位上限")
                            .font(.system(size: 11, design: .monospaced))
                            .foregroundStyle(palette.secondaryText)
                            .frame(width: 72, alignment: .leading)
                        Slider(value: Binding(
                            get: { strategies[idx].maxPos },
                            set: { strategies[idx].maxPos = $0 }
                        ), in: 1...10, step: 1)
                        Text("\(Int(strategies[idx].maxPos)) 手")
                            .font(.system(size: 11, weight: .bold, design: .monospaced))
                            .foregroundStyle(palette.primaryText)
                            .frame(width: 48, alignment: .trailing)
                    }
                    paramRow("说明", s.note)
                    Spacer(minLength: 0)
                    Text("仅本地 UI 状态；不部署 Gateway / Runtime。")
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundStyle(palette.mutedText)
                }
                .padding(14)
            } else {
                Spacer()
            }
        }
        .background(palette.panel)
    }

    private func paramRow(_ k: String, _ v: String) -> some View {
        HStack(alignment: .top) {
            Text(k)
                .font(.system(size: 11, design: .monospaced))
                .foregroundStyle(palette.secondaryText)
                .frame(width: 72, alignment: .leading)
            Text(v)
                .font(.system(size: 11, design: .monospaced))
                .foregroundStyle(palette.primaryText)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

// MARK: - Nodes (simplified graph)

private struct NodesDeskPane: View {
    let palette: TerminalPalette
    @State private var selected = "md"
    @State private var running = false
    @State private var log = "就绪 · 点击「运行管线」演示"

    private let nodes: [(id: String, title: String, x: CGFloat, y: CGFloat)] = [
        ("md", "行情", 0.12, 0.35),
        ("feat", "特征", 0.38, 0.22),
        ("sig", "信号", 0.38, 0.55),
        ("risk", "风控", 0.64, 0.38),
        ("ord", "下单", 0.88, 0.38),
    ]

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                Rectangle()
                    .fill(palette.accent)
                    .frame(width: 3, height: 12)
                Text("GRAPH")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundStyle(palette.secondaryText)
                Text("简化节点图")
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundStyle(palette.mutedText)
                Spacer()
                quantButton(running ? "运行中…" : "运行管线", palette: palette) {
                    running = true
                    log = "演示：行情 → 特征/信号 → 风控 → 下单（未真实发单）"
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                        running = false
                        log = "管线演示完成 · \(selected.uppercased()) 节点已选中"
                    }
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(palette.panelElevated)
            .overlay(alignment: .bottom) {
                Rectangle().fill(palette.hairline).frame(height: 1)
            }

            GeometryReader { geo in
                ZStack {
                    // edges
                    Path { path in
                        func pt(_ id: String) -> CGPoint {
                            let n = nodes.first { $0.id == id }!
                            return CGPoint(x: geo.size.width * n.x, y: geo.size.height * n.y)
                        }
                        for (a, b) in [("md", "feat"), ("md", "sig"), ("feat", "risk"), ("sig", "risk"), ("risk", "ord")] {
                            let p0 = pt(a)
                            let p1 = pt(b)
                            path.move(to: p0)
                            path.addLine(to: p1)
                        }
                    }
                    .stroke(palette.border, lineWidth: 1.5)

                    ForEach(nodes, id: \.id) { n in
                        let active = selected == n.id
                        Button {
                            selected = n.id
                            log = "选中节点：\(n.title)（\(n.id)）"
                        } label: {
                            VStack(spacing: 4) {
                                Text(n.title)
                                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                                    .foregroundStyle(active ? palette.accent : palette.primaryText)
                                Text(n.id.uppercased())
                                    .font(.system(size: 9, design: .monospaced))
                                    .foregroundStyle(palette.mutedText)
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 10)
                            .frame(width: 88)
                            .frame(minHeight: 48)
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
                Text(log)
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundStyle(palette.secondaryText)
                Spacer()
                Text("节点图为示意 · 非完整 Node Editor")
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundStyle(palette.mutedText)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(palette.panel)
            .overlay(alignment: .top) { Rectangle().fill(palette.border).frame(height: 1) }
        }
    }
}

// MARK: - Code

private struct CodeDeskPane: View {
    let palette: TerminalPalette
    @State private var source = DemoQuantData.sampleCode
    @State private var console = ">>> 就绪\n"

    var body: some View {
        GeometryReader { geo in
            let tallSplit = geo.size.height >= 420
            VStack(spacing: 0) {
                HStack(spacing: 8) {
                    Text("notebook · demo.py")
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundStyle(palette.secondaryText)
                    Spacer()
                    quantButton("运行", palette: palette) {
                        console += ">>> run demo.py\n[ok] signals=24 fills=0 (demo)\n[ok] sharpe≈1.42\n"
                    }
                    quantButton("清空控制台", palette: palette, filled: false) {
                        console = ">>> 就绪\n"
                    }
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .background(palette.panel)
                .overlay(alignment: .bottom) { Rectangle().fill(palette.border).frame(height: 1) }

                if tallSplit {
                    TextEditor(text: $source)
                        .font(.system(size: 12, design: .monospaced))
                        .scrollContentBackground(.hidden)
                        .foregroundStyle(palette.primaryText)
                        .padding(8)
                        .frame(maxHeight: .infinity)
                        .background(palette.panel)
                    consolePane.frame(height: max(120, geo.size.height * 0.28))
                } else {
                    TextEditor(text: $source)
                        .font(.system(size: 12, design: .monospaced))
                        .scrollContentBackground(.hidden)
                        .foregroundStyle(palette.primaryText)
                        .padding(8)
                        .frame(maxHeight: .infinity)
                        .background(palette.panel)
                    consolePane.frame(height: 110)
                }
            }
        }
    }

    private var consolePane: some View {
        VStack(alignment: .leading, spacing: 0) {
            quantSection("CONSOLE", "输出", palette: palette)
            ScrollView {
                Text(console)
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundStyle(palette.secondaryText)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(10)
            }
            .background(palette.canvas)
        }
        .overlay(alignment: .top) { Rectangle().fill(palette.border).frame(height: 1) }
    }
}

// MARK: - Quant Lab

private struct QuantLabDeskPane: View {
    let palette: TerminalPalette
    @State private var tab: LabTab = .factor

    var body: some View {
        VStack(spacing: 0) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(LabTab.allCases) { t in
                        quantChip(t.title, active: tab == t, palette: palette) { tab = t }
                    }
                }
                .padding(10)
            }
            .background(palette.panel)
            .overlay(alignment: .bottom) { Rectangle().fill(palette.border).frame(height: 1) }

            VStack(alignment: .leading, spacing: 12) {
                Text(tab.headline)
                    .font(.system(size: 14, weight: .semibold, design: .monospaced))
                    .foregroundStyle(palette.primaryText)
                Text(tab.detail)
                    .font(.system(size: 12))
                    .foregroundStyle(palette.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)

                LazyVGrid(columns: [GridItem(.adaptive(minimum: 140), spacing: 8)], spacing: 8) {
                    ForEach(tab.cards, id: \.0) { card in
                        VStack(alignment: .leading, spacing: 6) {
                            Text(card.0)
                                .font(.system(size: 10, weight: .bold, design: .monospaced))
                                .foregroundStyle(palette.mutedText)
                            Text(card.1)
                                .font(.system(size: 13, weight: .bold, design: .monospaced))
                                .foregroundStyle(palette.primaryText)
                        }
                        .padding(10)
                        .frame(maxWidth: .infinity, minHeight: 64, alignment: .leading)
                        .background(palette.panelElevated)
                        .overlay(Rectangle().stroke(palette.border, lineWidth: 1))
                    }
                }

                Spacer(minLength: 0)
                Text("同一演示宇宙 · 工作流切换不重置；未接训练/因子服务。")
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundStyle(palette.mutedText)
            }
            .padding(14)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(palette.panel)
        }
    }
}

private enum LabTab: String, CaseIterable, Identifiable {
    case factor, train, backtest, risk

    var id: String { rawValue }

    var title: String {
        switch self {
        case .factor: return "因子"
        case .train: return "训练"
        case .backtest: return "回测"
        case .risk: return "风险"
        }
    }

    var headline: String {
        switch self {
        case .factor: return "因子面板 · DEMO"
        case .train: return "训练试验账本 · DEMO"
        case .backtest: return "实验室回测 · DEMO"
        case .risk: return "风险检查 · DEMO"
        }
    }

    var detail: String {
        switch self {
        case .factor: return "选定合约宇宙后查看因子暴露与 IC 演示指标。"
        case .train: return "试验次数只增不减（演示）；Sharpe 带实验惩罚提示。"
        case .backtest: return "与「回测」模块同源演示口径，成本/滑点为占位。"
        case .risk: return "集中度、杠杆、回撤闸演示；不替代 Guardian。"
        }
    }

    var cards: [(String, String)] {
        switch self {
        case .factor: return [("IC", "0.062"), ("换手", "18%"), ("覆盖", "42 品种"), ("衰减", "12d")]
        case .train: return [("试验", "17"), ("最佳 Sharpe", "1.21"), ("惩罚后", "0.98"), ("状态", "idle")]
        case .backtest: return [("收益", "+9.4%"), ("回撤", "-5.1%"), ("成交", "92"), ("费用", "1.2k")]
        case .risk: return [("毛敞口", "1.4x"), ("净敞口", "0.6x"), ("集中度", "28%"), ("闸门", "OK")]
        }
    }
}

// MARK: - QuantLib

private struct QuantLibDeskPane: View {
    let palette: TerminalPalette
    @State private var tool: LibTool = .forward
    @State private var spotText = "4128.6"
    @State private var rateText = "1.8"
    @State private var tenorText = "0.25"
    @State private var result = "—"

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 6) {
                ForEach(LibTool.allCases) { t in
                    quantChip(t.title, active: tool == t, palette: palette) { tool = t; result = "—" }
                }
                Spacer()
            }
            .padding(10)
            .background(palette.panel)
            .overlay(alignment: .bottom) { Rectangle().fill(palette.border).frame(height: 1) }

            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 10) {
                    field("标的/现价", $spotText)
                    field("利率 %", $rateText)
                    field("期限 年", $tenorText)
                    quantButton("计算演示", palette: palette, action: compute)
                    Text(tool.hint)
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundStyle(palette.mutedText)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                }
                .frame(maxWidth: 320)
                .padding(14)

                VStack(alignment: .leading, spacing: 10) {
                    quantSection("RESULT", "结果", palette: palette)
                    Text(result)
                        .font(.system(size: 22, weight: .bold, design: .monospaced))
                        .foregroundStyle(palette.primaryText)
                        .padding(14)
                    Text("本地简化公式演示；未链接 QuantLib / C++ 核心。")
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundStyle(palette.mutedText)
                        .padding(.horizontal, 14)
                    Spacer()
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .background(palette.panelElevated)
                .overlay(Rectangle().stroke(palette.border, lineWidth: 1))
            }
            .padding(10)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(palette.panel)
        }
    }

    private func field(_ title: String, _ text: Binding<String>) -> some View {
        HStack {
            Text(title)
                .font(.system(size: 11, design: .monospaced))
                .foregroundStyle(palette.secondaryText)
                .frame(width: 88, alignment: .leading)
            TextField(title, text: text)
                .textFieldStyle(.plain)
                .font(.system(size: 12, design: .monospaced))
                .foregroundStyle(palette.primaryText)
                .padding(6)
                .background(palette.canvas)
                .overlay(Rectangle().stroke(palette.border, lineWidth: 1))
        }
    }

    private func compute() {
        let spot = Double(spotText) ?? 0
        let rate = (Double(rateText) ?? 0) / 100
        let t = Double(tenorText) ?? 0
        switch tool {
        case .forward:
            let fwd = spot * exp(rate * t)
            result = String(format: "F ≈ %.2f", fwd)
        case .df:
            let df = exp(-rate * t)
            result = String(format: "DF ≈ %.6f", df)
        case .carry:
            let carry = spot * (exp(rate * t) - 1)
            result = String(format: "Carry ≈ %.2f", carry)
        }
    }
}

private enum LibTool: String, CaseIterable, Identifiable {
    case forward, df, carry

    var id: String { rawValue }

    var title: String {
        switch self {
        case .forward: return "远期"
        case .df: return "折现"
        case .carry: return "持有成本"
        }
    }

    var hint: String {
        switch self {
        case .forward: return "F = S · e^(rT) 简化无股息模型。"
        case .df: return "DF = e^(-rT) 连续复利折现。"
        case .carry: return "近似持有成本 = S · (e^(rT) − 1)。"
        }
    }
}

// MARK: - Demo data / chart

private struct DemoStrategy: Identifiable {
    var id: String
    var name: String
    var tag: String
    var symbol: String
    var bar: String
    var note: String
    var enabled: Bool
    var maxPos: Double
}

private enum DemoQuantData {
    static var strategies: [DemoStrategy] = [
        .init(id: "s1", name: "IF 均线交叉", tag: "趋势 · 股指", symbol: "IF2603", bar: "5m", note: "快慢均线交叉 + 成交量过滤", enabled: true, maxPos: 2),
        .init(id: "s2", name: "黑色基差回归", tag: "套利 · 黑色", symbol: "rb2705", bar: "15m", note: "成材-矿价差均值回归", enabled: false, maxPos: 4),
        .init(id: "s3", name: "铜库存事件", tag: "事件 · 有色", symbol: "cu2603", bar: "1H", note: "仓单周度边际 + 夜盘波动闸", enabled: true, maxPos: 1),
    ]

    static let sampleCode = """
    # mystabx demo notebook — 不执行真实交易
    symbol = "IF2603"
    fast, slow = 10, 30

    def generate_signals(closes):
        # 演示：均线交叉信号占位
        return [1 if i % 17 == 0 else 0 for i in range(len(closes))]

    print("demo ready", symbol)
    """

    static func equity(seed: String) -> [Double] {
        var rng = seed.unicodeScalars.reduce(UInt64(0)) { $0 &+ UInt64($1.value) }
        func next() -> Double {
            rng = rng &* 6364136223846793005 &+ 1
            return Double(rng % 1000) / 1000
        }
        var v = 100.0
        return (0..<64).map { _ in
            v += (next() - 0.42) * 1.6
            return v
        }
    }
}

private struct DemoLineChart: View {
    let values: [Double]
    let palette: TerminalPalette

    var body: some View {
        GeometryReader { geo in
            let minV = values.min() ?? 0
            let maxV = values.max() ?? 1
            let span = max(maxV - minV, 0.0001)
            Path { path in
                for i in 1..<4 {
                    let y = geo.size.height * CGFloat(i) / 4
                    path.move(to: CGPoint(x: 0, y: y))
                    path.addLine(to: CGPoint(x: geo.size.width, y: y))
                }
            }
            .stroke(palette.hairline, lineWidth: 1)

            Path { path in
                for (i, v) in values.enumerated() {
                    let x = geo.size.width * CGFloat(i) / CGFloat(max(values.count - 1, 1))
                    let y = geo.size.height * (1 - CGFloat((v - minV) / span))
                    if i == 0 { path.move(to: CGPoint(x: x, y: y)) }
                    else { path.addLine(to: CGPoint(x: x, y: y)) }
                }
            }
            .stroke(palette.accent.opacity(0.9), lineWidth: 1.5)
        }
        .background(palette.canvas)
        .overlay(Rectangle().stroke(palette.border, lineWidth: 1))
    }
}

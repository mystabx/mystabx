//
//  NewsBoardView.swift
//  mystabx
//
//  P5 资讯：Fincept NEWS 风 — 列表 / 筛选 / BREAKING 可选。
//  演示 wire；不接真实资讯源。
//

import SwiftUI

struct NewsBoardView: View {
    let palette: TerminalPalette

    @State private var selected: NewsItem?
    @State private var category: NewsCategoryFilter = .all
    @State private var impact: NewsImpactFilter = .all
    @State private var breakingOnly = false
    @State private var query = ""

    private var filtered: [NewsItem] {
        DashboardDemoData.news.filter { item in
            if breakingOnly && !item.breaking { return false }
            if category != .all && item.category != category.title { return false }
            if impact != .all && item.impact != impact.title { return false }
            if !query.isEmpty {
                let q = query.lowercased()
                let hay = "\(item.headline) \(item.source) \(item.category) \(item.summary)".lowercased()
                if !hay.contains(q) { return false }
            }
            return true
        }
    }

    var body: some View {
        GeometryReader { geo in
            let wide = geo.size.width >= 920

            VStack(spacing: 0) {
                filterStrip
                if wide {
                    HStack(spacing: 0) {
                        newsList
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                        detailPane
                            .frame(width: max(300, geo.size.width * 0.38))
                            .frame(maxHeight: .infinity)
                    }
                } else {
                    VStack(spacing: 0) {
                        newsList
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                        if selected != nil {
                            detailPane
                                .frame(height: max(180, geo.size.height * 0.34))
                        }
                    }
                }
            }
        }
        .background(palette.canvas)
        .onAppear {
            if selected == nil {
                selected = filtered.first ?? DashboardDemoData.news.first
            }
        }
        .onChange(of: breakingOnly) { _, _ in syncSelection() }
        .onChange(of: category) { _, _ in syncSelection() }
        .onChange(of: impact) { _, _ in syncSelection() }
        .onChange(of: query) { _, _ in syncSelection() }
    }

    private func syncSelection() {
        if let selected, filtered.contains(where: { $0.id == selected.id }) { return }
        self.selected = filtered.first
    }

    // MARK: - Filters

    private var filterStrip: some View {
        VStack(spacing: 8) {
            HStack(spacing: 8) {
                Text("NEWS")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundStyle(palette.accent)
                Text("资讯")
                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
                    .foregroundStyle(palette.primaryText)
                Text("WIRE · DEMO")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundStyle(palette.mutedText)

                Spacer(minLength: 8)

                TextField("搜索标题 / 来源…", text: $query)
                    .textFieldStyle(.plain)
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundStyle(palette.primaryText)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 6)
                    .frame(maxWidth: 220)
                    .frame(minHeight: 28)
                    .background(palette.canvas)
                    .overlay(Rectangle().stroke(palette.border, lineWidth: 1))

                breakingToggle

                Text("\(filtered.count)")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundStyle(palette.mutedText)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    Text("分类")
                        .font(.system(size: 9, weight: .bold, design: .monospaced))
                        .foregroundStyle(palette.mutedText)
                    ForEach(NewsCategoryFilter.allCases) { item in
                        filterChip(
                            title: item.title,
                            active: category == item,
                            accent: palette.accent
                        ) { category = item }
                    }
                    Text("影响")
                        .font(.system(size: 9, weight: .bold, design: .monospaced))
                        .foregroundStyle(palette.mutedText)
                        .padding(.leading, 8)
                    ForEach(NewsImpactFilter.allCases) { item in
                        filterChip(
                            title: item.title,
                            active: impact == item,
                            accent: impactAccent(item)
                        ) { impact = item }
                    }
                }
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(palette.panel)
        .overlay(alignment: .bottom) {
            Rectangle().fill(palette.border).frame(height: 1)
        }
    }

    private var breakingToggle: some View {
        Button {
            breakingOnly.toggle()
        } label: {
            HStack(spacing: 6) {
                Circle()
                    .fill(breakingOnly ? palette.up : palette.mutedText.opacity(0.5))
                    .frame(width: 6, height: 6)
                Text("BREAKING")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundStyle(breakingOnly ? palette.up : palette.secondaryText)
                Text("仅突发")
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundStyle(breakingOnly ? palette.up.opacity(0.85) : palette.mutedText)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .frame(minHeight: 28)
            .background(breakingOnly ? palette.up.opacity(0.14) : palette.panelElevated)
            .overlay(Rectangle().stroke(breakingOnly ? palette.up.opacity(0.7) : palette.border, lineWidth: 1))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help("可选：只显示 BREAKING 快讯")
    }

    private func filterChip(title: String, active: Bool, accent: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .foregroundStyle(active ? accent : palette.secondaryText)
                .padding(.horizontal, 8)
                .padding(.vertical, 5)
                .frame(minHeight: 26)
                .background(active ? accent.opacity(0.14) : palette.panelElevated)
                .overlay(Rectangle().stroke(active ? accent.opacity(0.7) : palette.border, lineWidth: 1))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func impactAccent(_ filter: NewsImpactFilter) -> Color {
        switch filter {
        case .high: return palette.up
        case .mid: return palette.accent
        case .low: return palette.secondaryText
        case .all: return palette.accent
        }
    }

    // MARK: - List

    private var newsList: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                Rectangle()
                    .fill(palette.accent)
                    .frame(width: 3, height: 12)
                Text("FEED")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundStyle(palette.secondaryText)
                Text("快讯列表")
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

            if filtered.isEmpty {
                VStack(spacing: 8) {
                    Spacer()
                    Text("无匹配资讯")
                        .font(.system(size: 13, weight: .semibold, design: .monospaced))
                        .foregroundStyle(palette.secondaryText)
                    Text("调整筛选或关闭 BREAKING")
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundStyle(palette.mutedText)
                    Spacer()
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(palette.panel)
            } else {
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(filtered) { item in
                            newsRow(item)
                            Divider().overlay(palette.hairline)
                        }
                    }
                }
                .background(palette.panel)
            }
        }
        .overlay(alignment: .trailing) {
            Rectangle().fill(palette.border).frame(width: 1)
        }
    }

    private func newsRow(_ item: NewsItem) -> some View {
        let isSel = selected?.id == item.id
        return Button {
            selected = item
        } label: {
            HStack(alignment: .top, spacing: 10) {
                Text(item.time)
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundStyle(palette.mutedText)
                    .frame(width: 44, alignment: .leading)

                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 6) {
                        if item.breaking {
                            Text("BREAKING")
                                .font(.system(size: 9, weight: .bold, design: .monospaced))
                                .foregroundStyle(palette.up)
                                .padding(.horizontal, 5)
                                .padding(.vertical, 2)
                                .background(palette.up.opacity(0.14))
                                .overlay(Rectangle().stroke(palette.up.opacity(0.55), lineWidth: 1))
                        }
                        Text(item.source)
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundStyle(palette.accent)
                        Text(item.category)
                            .font(.system(size: 10, design: .monospaced))
                            .foregroundStyle(palette.secondaryText)
                        Text(item.impact)
                            .font(.system(size: 9, weight: .bold, design: .monospaced))
                            .foregroundStyle(impactColor(item.impact))
                            .padding(.horizontal, 5)
                            .padding(.vertical, 2)
                            .background(impactColor(item.impact).opacity(0.12))
                            .overlay(Rectangle().stroke(impactColor(item.impact).opacity(0.35), lineWidth: 1))
                        Spacer(minLength: 0)
                    }
                    Text(item.headline)
                        .font(.system(size: 12, weight: .semibold, design: .default))
                        .foregroundStyle(palette.primaryText)
                        .multilineTextAlignment(.leading)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
            .background(isSel ? palette.accentSoft : Color.clear)
            .overlay(alignment: .leading) {
                Rectangle()
                    .fill(isSel ? palette.accent : Color.clear)
                    .frame(width: 2)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    // MARK: - Detail

    private var detailPane: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                Rectangle()
                    .fill(palette.accent)
                    .frame(width: 3, height: 12)
                Text("STORY")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundStyle(palette.secondaryText)
                Text("详情")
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

            if let item = selected {
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack(spacing: 8) {
                            if item.breaking {
                                Text("BREAKING")
                                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                                    .foregroundStyle(palette.up)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 3)
                                    .background(palette.up.opacity(0.14))
                                    .overlay(Rectangle().stroke(palette.up.opacity(0.55), lineWidth: 1))
                            }
                            Text(item.time)
                                .font(.system(size: 11, weight: .bold, design: .monospaced))
                                .foregroundStyle(palette.mutedText)
                            Text(item.source)
                                .font(.system(size: 11, weight: .bold, design: .monospaced))
                                .foregroundStyle(palette.accent)
                            Text(item.category)
                                .font(.system(size: 11, design: .monospaced))
                                .foregroundStyle(palette.secondaryText)
                            Spacer()
                            Text("影响 · \(item.impact)")
                                .font(.system(size: 11, weight: .bold, design: .monospaced))
                                .foregroundStyle(impactColor(item.impact))
                        }

                        Text(item.headline)
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(palette.primaryText)
                            .fixedSize(horizontal: false, vertical: true)

                        Text(item.summary)
                            .font(.system(size: 12))
                            .foregroundStyle(palette.secondaryText)
                            .fixedSize(horizontal: false, vertical: true)
                            .lineSpacing(3)

                        Rectangle().fill(palette.hairline).frame(height: 1)

                        Text("演示资讯 · 未接 RSS / 交易所快讯源；后续可挂 Monitor。")
                            .font(.system(size: 10, design: .monospaced))
                            .foregroundStyle(palette.mutedText)
                    }
                    .padding(14)
                }
            } else {
                Spacer()
                Text("点选左侧快讯查看详情")
                    .font(.system(size: 12, design: .monospaced))
                    .foregroundStyle(palette.mutedText)
                    .frame(maxWidth: .infinity)
                Spacer()
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(palette.panel)
    }

    private func impactColor(_ impact: String) -> Color {
        switch impact {
        case "高": return palette.up
        case "中": return palette.accent
        default: return palette.secondaryText
        }
    }
}

enum NewsCategoryFilter: String, CaseIterable, Identifiable {
    case all, macro, black, energy, equity, chem, metal, precious, shipping

    var id: String { rawValue }

    var title: String {
        switch self {
        case .all: return "全部"
        case .macro: return "宏观"
        case .black: return "黑色"
        case .energy: return "能源"
        case .equity: return "股指"
        case .chem: return "化工"
        case .metal: return "有色"
        case .precious: return "贵金属"
        case .shipping: return "航运"
        }
    }
}

enum NewsImpactFilter: String, CaseIterable, Identifiable {
    case all, high, mid, low

    var id: String { rawValue }

    var title: String {
        switch self {
        case .all: return "全部"
        case .high: return "高"
        case .mid: return "中"
        case .low: return "低"
        }
    }
}

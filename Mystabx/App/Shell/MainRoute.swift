//
//  MainRoute.swift
//  mystabx
//
//  Main-shell destinations aligned to product-design §5.3
//  (行情/交易台、策略/回测、研究/实验、风控、系统偏好与审计).
//  No RBAC / 用户权限菜单 — cancelled by product.
//

import SwiftUI

enum MainRoute: String, Hashable, CaseIterable, Identifiable {
    case workbench
    case marketQuotes
    case marketWatchlist
    case tradeDesk
    case tradePositions
    case strategies
    case backtest
    case research
    case risk
    case preferences
    case audit

    var id: String { rawValue }

    var title: String {
        switch self {
        case .workbench: return "工作台"
        case .marketQuotes: return "行情表"
        case .marketWatchlist: return "自选"
        case .tradeDesk: return "下单台"
        case .tradePositions: return "持仓与资金"
        case .strategies: return "策略"
        case .backtest: return "回测"
        case .research: return "研究 / 实验"
        case .risk: return "风控"
        case .preferences: return "本地偏好"
        case .audit: return "审计"
        }
    }

    var systemImage: String {
        switch self {
        case .workbench: return "square.grid.2x2"
        case .marketQuotes: return "chart.line.uptrend.xyaxis"
        case .marketWatchlist: return "star"
        case .tradeDesk: return "arrow.left.arrow.right"
        case .tradePositions: return "briefcase"
        case .strategies: return "slider.horizontal.3"
        case .backtest: return "clock.arrow.circlepath"
        case .research: return "flask"
        case .risk: return "shield.checkered"
        case .preferences: return "gearshape"
        case .audit: return "doc.text.magnifyingglass"
        }
    }

    /// Short copy for placeholder pages (shell-first; no business UI yet).
    var placeholderSummary: String {
        switch self {
        case .workbench:
            return "本机操作总览入口。后续汇总仿真状态、自选摘要与快捷入口（product-design §2.2 / §5.3）。"
        case .marketQuotes:
            return "行情表、盘口与高密度盯盘占位（product-design §5.3 · 行情）。"
        case .marketWatchlist:
            return "自选合约列表占位（product-design §5.3 · 自选）。"
        case .tradeDesk:
            return "仿真下单台占位：下单 / 撤单意图经 Guardian，不直连 CTP（product-design §5.3 · 仿真交易台）。"
        case .tradePositions:
            return "持仓、资金与成交核对占位（product-design §5.3 · 持仓）。"
        case .strategies:
            return "策略列表与配置编辑入口占位；执行仍在 C++ / 受控侧车（product-design §5.3 · 策略工作台）。"
        case .backtest:
            return "回测结果与净值 / 成交浏览占位（product-design §5.3 · 回测页）。"
        case .research:
            return "快照、实验与产物索引侧栏占位（product-design §5.3 · 研究 / 实验）。"
        case .risk:
            return "Guardian 风控参数查看与受控修改占位；写路径须审计（product-design §5.3 · 风控）。"
        case .preferences:
            return "本机偏好与本地设置面板占位（product-design §5.3 · 系统设置）。"
        case .audit:
            return "操作 / 风险事件浏览器占位（读 audit JSONL / 索引；product-design §5.3 · 审计列表）。"
        }
    }

    var docAnchor: String {
        switch self {
        case .workbench:
            return "product-design §2.2 核心场景 · §5.3 原生视图映射"
        case .marketQuotes, .marketWatchlist, .tradeDesk, .tradePositions:
            return "product-design §5.3 · 行情 / 自选 / 仿真交易台"
        case .strategies, .backtest:
            return "product-design §5.3 · 策略工作台 / 回测页"
        case .research:
            return "product-design §5.3 · 研究 / 实验"
        case .risk:
            return "product-design §5.3 · 风控参数 · architecture §10 Guardian"
        case .preferences:
            return "product-design §5.3 · 系统设置 / 本地偏好"
        case .audit:
            return "product-design §5.3 · 审计列表 · audit-logging.md"
        }
    }
}

enum MainMenuSection: String, CaseIterable, Identifiable {
    case workbench
    case market
    case trade
    case strategy
    case research
    case risk
    case system

    var id: String { rawValue }

    var title: String {
        switch self {
        case .workbench: return "工作台"
        case .market: return "行情"
        case .trade: return "交易"
        case .strategy: return "策略 / 回测"
        case .research: return "研究 / 实验"
        case .risk: return "风控"
        case .system: return "系统"
        }
    }

    var routes: [MainRoute] {
        switch self {
        case .workbench: return [.workbench]
        case .market: return [.marketQuotes, .marketWatchlist]
        case .trade: return [.tradeDesk, .tradePositions]
        case .strategy: return [.strategies, .backtest]
        case .research: return [.research]
        case .risk: return [.risk]
        case .system: return [.preferences, .audit]
        }
    }

    /// Single-item sections render as a top-level row (no nested disclosure).
    var isFlat: Bool { routes.count == 1 }
}

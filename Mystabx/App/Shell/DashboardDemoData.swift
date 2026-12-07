//
//  DashboardDemoData.swift
//  mystabx
//
//  Static demo feed for Fincept-mapped post-login Dashboard (futures desk).
//

import Foundation

/// Main module tabs (Fincept order; Chinese labels, futures-desk wording).
enum DashboardModule: String, CaseIterable, Identifiable {
    case dashboard
    case markets
    case crypto
    case equity
    case portfolio
    case news
    case aiChat
    case backtest
    case algo
    case nodes
    case code
    case quantLab
    case quantlib
    case settings
    case profile

    var id: String { rawValue }

    /// Nav / placeholder title.
    var title: String {
        switch self {
        case .dashboard: return "工作台"
        case .markets: return "行情"
        case .crypto: return "加密"
        case .equity: return "股指"
        case .portfolio: return "组合"
        case .news: return "资讯"
        case .aiChat: return "AI对话"
        case .backtest: return "回测"
        case .algo: return "策略"
        case .nodes: return "节点"
        case .code: return "代码"
        case .quantLab: return "量化实验室"
        case .quantlib: return "QuantLib"
        case .settings: return "设置"
        case .profile: return "个人资料"
        }
    }

    var placeholderTitle: String { title }
}

struct QuoteTick: Identifiable, Hashable {
    var id: String { symbol }
    var symbol: String
    var name: String
    var last: Double
    var changePct: Double

    /// Demo-derived absolute change (Fincept CHG column).
    var changeAbs: Double { last * changePct / 100.0 }

    /// Demo day high / low placeholders (no live feed).
    var high: Double { last * (1 + max(abs(changePct), 0.15) / 100.0 * 0.7) }
    var low: Double { last * (1 - max(abs(changePct), 0.15) / 100.0 * 0.85) }
}

struct HeatCell: Identifiable, Hashable {
    var id: String { name }
    var name: String
    var changePct: Double
}

struct MoverRow: Identifiable, Hashable {
    var id: String { symbol }
    var symbol: String
    var name: String
    var changePct: Double
    var volume: String
}

struct NewsItem: Identifiable, Hashable {
    var id: String { "\(time)-\(headline)" }
    var time: String
    var source: String
    var headline: String
    var impact: String
}

struct CalendarEvent: Identifiable, Hashable {
    var id: String { "\(time)-\(title)" }
    var time: String
    var region: String
    var title: String
    var importance: Int
    var actual: String
    var forecast: String
}

struct FXRow: Identifiable, Hashable {
    var id: String { pair }
    var pair: String
    var last: Double
    var changePct: Double
}

struct MarketSession: Identifiable, Hashable {
    var id: String { name }
    var name: String
    var status: String
    var localHours: String
    var isOpen: Bool
}

struct BreadthBasket: Identifiable, Hashable {
    var id: String { name }
    var name: String
    var advancing: Int
    var total: Int
}

enum DashboardDemoData {
    static let ticker: [QuoteTick] = [
        .init(symbol: "IF2603", name: "沪深300", last: 4128.6, changePct: 0.42),
        .init(symbol: "IH2603", name: "上证50", last: 2684.2, changePct: -0.18),
        .init(symbol: "IC2603", name: "中证500", last: 5821.4, changePct: 0.71),
        .init(symbol: "IM2603", name: "中证1000", last: 6412.8, changePct: 0.55),
        .init(symbol: "rb2705", name: "螺纹钢", last: 3482, changePct: 1.24),
        .init(symbol: "i2705", name: "铁矿石", last: 812.5, changePct: 0.86),
        .init(symbol: "jm2705", name: "焦煤", last: 1186, changePct: -0.64),
        .init(symbol: "au2604", name: "黄金", last: 618.4, changePct: 0.22),
        .init(symbol: "ag2604", name: "白银", last: 7452, changePct: -0.31),
        .init(symbol: "sc2603", name: "原油", last: 548.7, changePct: -0.48),
        .init(symbol: "cu2603", name: "铜", last: 76840, changePct: 0.37),
        .init(symbol: "m2705", name: "豆粕", last: 2864, changePct: 0.14),
        .init(symbol: "TA605", name: "PTA", last: 5288, changePct: -0.92),
        .init(symbol: "FG605", name: "玻璃", last: 1186, changePct: 1.58),
    ]

    static let indices: [QuoteTick] = Array(ticker.prefix(8))

    static let sectors: [HeatCell] = [
        .init(name: "黑色", changePct: 1.12),
        .init(name: "有色", changePct: 0.48),
        .init(name: "能源", changePct: -0.36),
        .init(name: "化工", changePct: -0.74),
        .init(name: "农产品", changePct: 0.21),
        .init(name: "软商品", changePct: 0.88),
        .init(name: "贵金属", changePct: 0.09),
        .init(name: "股指", changePct: 0.38),
        .init(name: "国债", changePct: -0.12),
        .init(name: "航运", changePct: 1.45),
        .init(name: "建材", changePct: 0.96),
        .init(name: "油脂", changePct: -0.28),
    ]

    static let riskScore: Double = 68
    static let riskLabel = "Risk-On"
    static let vixProxy = 14.8
    static let advancing = 186
    static let declining = 142
    static let unchanged = 24

    static let gainers: [MoverRow] = [
        .init(symbol: "FG605", name: "玻璃", changePct: 1.58, volume: "42.1万手"),
        .init(symbol: "rb2705", name: "螺纹", changePct: 1.24, volume: "186万手"),
        .init(symbol: "hc2705", name: "热卷", changePct: 1.08, volume: "96万手"),
        .init(symbol: "i2705", name: "铁矿", changePct: 0.86, volume: "72万手"),
        .init(symbol: "IC2603", name: "中证500", changePct: 0.71, volume: "8.4万手"),
    ]

    static let losers: [MoverRow] = [
        .init(symbol: "TA605", name: "PTA", changePct: -0.92, volume: "58万手"),
        .init(symbol: "jm2705", name: "焦煤", changePct: -0.64, volume: "31万手"),
        .init(symbol: "sc2603", name: "原油", changePct: -0.48, volume: "12万手"),
        .init(symbol: "ag2604", name: "白银", changePct: -0.31, volume: "21万手"),
        .init(symbol: "IH2603", name: "上证50", changePct: -0.18, volume: "4.2万手"),
    ]

    static let news: [NewsItem] = [
        .init(time: "09:42", source: "上期所", headline: "铜库存周度下降，夜盘持仓回升", impact: "中"),
        .init(time: "10:05", source: "大商所", headline: "铁矿石仓单连续三日净流出", impact: "高"),
        .init(time: "10:28", source: "中金所", headline: "股指期货成交额环比 +6.2%", impact: "中"),
        .init(time: "11:01", source: "宏观", headline: "社融预期上修，债市情绪转弱", impact: "高"),
        .init(time: "13:16", source: "能源", headline: "Brent 回落，SC 贴水扩大", impact: "中"),
        .init(time: "14:02", source: "化工", headline: "PTA 装置检修预期增强", impact: "低"),
    ]

    static let calendar: [CalendarEvent] = [
        .init(time: "09:30", region: "CN", title: "工业增加值 YoY", importance: 3, actual: "5.4%", forecast: "5.2%"),
        .init(time: "10:00", region: "CN", title: "固定资产投资 YTD", importance: 2, actual: "3.5%", forecast: "3.4%"),
        .init(time: "21:30", region: "US", title: "初请失业金人数", importance: 3, actual: "—", forecast: "220K"),
        .init(time: "22:00", region: "US", title: "ISM 服务业 PMI", importance: 3, actual: "—", forecast: "52.8"),
        .init(time: "03:00", region: "EU", title: "欧央行会议纪要", importance: 2, actual: "—", forecast: "—"),
    ]

    static let fx: [FXRow] = [
        .init(pair: "USD/CNH", last: 7.2482, changePct: -0.08),
        .init(pair: "EUR/USD", last: 1.0584, changePct: -0.18),
        .init(pair: "USD/JPY", last: 150.42, changePct: 0.22),
        .init(pair: "AUD/USD", last: 0.6488, changePct: 0.14),
    ]

    static let commodities: [FXRow] = [
        .init(pair: "XAU", last: 2742.8, changePct: 0.22),
        .init(pair: "Brent", last: 74.12, changePct: -0.48),
        .init(pair: "铜 LME", last: 9682, changePct: 0.37),
        .init(pair: "铁矿 62%", last: 104.5, changePct: 0.86),
    ]

    static let deskNote = """
    Desk Note · 演示台
    · 黑色链：螺纹/热卷共振上行，关注成材-矿价差是否继续走阔。
    · 股指：IF/IC 升水收敛，短线偏多但仓位宜分层。
    · 风险：夜盘外盘波动放大时，自动只平闸保持开启。
    · 数据均为演示行情，未接 CTP。
    """

    static let breadthBaskets: [BreadthBasket] = [
        .init(name: "股指主力", advancing: 5, total: 8),
        .init(name: "商品板块", advancing: 8, total: 12),
        .init(name: "全球指数", advancing: 3, total: 6),
    ]

    static let globalSnapshot: [QuoteTick] = [
        .init(symbol: "VIX", name: "波动率", last: 14.82, changePct: -3.10),
        .init(symbol: "US10Y", name: "美债10Y", last: 4.32, changePct: 0.09),
        .init(symbol: "DXY", name: "美元指数", last: 104.2, changePct: 0.14),
        .init(symbol: "XAU", name: "黄金", last: 2742.8, changePct: 0.22),
        .init(symbol: "Brent", name: "布伦特", last: 74.12, changePct: -0.48),
        .init(symbol: "BTC", name: "比特币", last: 97840, changePct: 1.12),
    ]

    static let sessions: [MarketSession] = [
        .init(name: "上期所 / 能源", status: "日盘", localHours: "09:00–15:00", isOpen: true),
        .init(name: "大商所 / 郑商所", status: "日盘", localHours: "09:00–15:00", isOpen: true),
        .init(name: "中金所", status: "日盘", localHours: "09:30–15:00", isOpen: true),
        .init(name: "夜盘商品", status: "待开", localHours: "21:00–02:30", isOpen: false),
        .init(name: "CME 金属", status: "开盘", localHours: "06:00–05:00", isOpen: true),
        .init(name: "NYMEX 原油", status: "开盘", localHours: "06:00–05:00", isOpen: true),
    ]

    static func pct(_ value: Double) -> String {
        let sign = value > 0 ? "+" : ""
        return String(format: "%@%.2f%%", sign, value)
    }

    static func price(_ value: Double) -> String {
        if value >= 1000 {
            return String(format: "%.1f", value)
        }
        if value >= 100 {
            return String(format: "%.2f", value)
        }
        return String(format: "%.4f", value)
    }
}

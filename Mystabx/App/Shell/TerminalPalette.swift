//
//  TerminalPalette.swift
//  mystabx
//
//  Fincept Terminal chrome: deep black · monospace · orange select · green LIVE · red LOGOUT.
//  Futures desk quotes: 红涨绿跌.
//

import SwiftUI

struct TerminalPalette {
    let isDark: Bool

    /// Near-black canvas (Fincept board).
    var canvas: Color {
        isDark
            ? Color(red: 0 / 255, green: 0 / 255, blue: 0 / 255)
            : Color(red: 241 / 255, green: 245 / 255, blue: 249 / 255)
    }

    var panel: Color {
        isDark
            ? Color(red: 10 / 255, green: 10 / 255, blue: 10 / 255)
            : Color.white
    }

    var panelElevated: Color {
        isDark
            ? Color(red: 18 / 255, green: 18 / 255, blue: 18 / 255)
            : Color(red: 248 / 255, green: 250 / 255, blue: 252 / 255)
    }

    var border: Color {
        isDark
            ? Color(red: 42 / 255, green: 42 / 255, blue: 42 / 255)
            : Color(red: 203 / 255, green: 213 / 255, blue: 225 / 255)
    }

    var hairline: Color {
        isDark
            ? Color.white.opacity(0.08)
            : Color.black.opacity(0.06)
    }

    var primaryText: Color {
        isDark
            ? Color(red: 235 / 255, green: 235 / 255, blue: 235 / 255)
            : Color(red: 15 / 255, green: 23 / 255, blue: 42 / 255)
    }

    var secondaryText: Color {
        isDark
            ? Color(red: 160 / 255, green: 160 / 255, blue: 160 / 255)
            : Color(red: 100 / 255, green: 116 / 255, blue: 139 / 255)
    }

    var mutedText: Color {
        isDark
            ? Color(red: 110 / 255, green: 110 / 255, blue: 110 / 255)
            : Color(red: 148 / 255, green: 163 / 255, blue: 184 / 255)
    }

    /// Fincept chrome orange — selected tabs / primary fills.
    var accent: Color {
        Color(red: 245 / 255, green: 158 / 255, blue: 11 / 255)
    }

    var accentSoft: Color { accent.opacity(isDark ? 0.22 : 0.14) }

    /// Brand blue (AppIcon) — wordmark / secondary brand only.
    var brand: Color { Color.accentColor }

    /// LIVE lamp / open session.
    var live: Color {
        Color(red: 34 / 255, green: 197 / 255, blue: 94 / 255)
    }

    /// LOGOUT / 涨（国内期货惯例：红）
    var up: Color {
        Color(red: 239 / 255, green: 68 / 255, blue: 68 / 255)
    }

    /// 跌（国内期货惯例：绿）
    var down: Color {
        Color(red: 16 / 255, green: 185 / 255, blue: 129 / 255)
    }

    /// Square Fincept chrome — no soft radii.
    var chromeRadius: CGFloat { 0 }

    func change(_ value: Double) -> Color {
        if value > 0 { return up }
        if value < 0 { return down }
        return secondaryText
    }
}

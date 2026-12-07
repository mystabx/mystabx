//
//  TerminalPalette.swift
//  mystabx
//
//  Fincept-style terminal colors; light/dark via AppThemeController.
//  Futures desk: 红涨绿跌.
//

import SwiftUI

struct TerminalPalette {
    let isDark: Bool

    var canvas: Color {
        isDark
            ? Color(red: 8 / 255, green: 11 / 255, blue: 18 / 255)
            : Color(red: 241 / 255, green: 245 / 255, blue: 249 / 255)
    }

    var panel: Color {
        isDark
            ? Color(red: 15 / 255, green: 20 / 255, blue: 30 / 255)
            : Color.white
    }

    var panelElevated: Color {
        isDark
            ? Color(red: 20 / 255, green: 27 / 255, blue: 40 / 255)
            : Color(red: 248 / 255, green: 250 / 255, blue: 252 / 255)
    }

    var border: Color {
        isDark
            ? Color(red: 42 / 255, green: 52 / 255, blue: 70 / 255)
            : Color(red: 203 / 255, green: 213 / 255, blue: 225 / 255)
    }

    var hairline: Color {
        isDark
            ? Color.white.opacity(0.06)
            : Color.black.opacity(0.06)
    }

    var primaryText: Color {
        isDark
            ? Color(red: 226 / 255, green: 232 / 255, blue: 240 / 255)
            : Color(red: 15 / 255, green: 23 / 255, blue: 42 / 255)
    }

    var secondaryText: Color {
        isDark
            ? Color(red: 148 / 255, green: 163 / 255, blue: 184 / 255)
            : Color(red: 100 / 255, green: 116 / 255, blue: 139 / 255)
    }

    var mutedText: Color {
        isDark
            ? Color(red: 100 / 255, green: 116 / 255, blue: 139 / 255)
            : Color(red: 148 / 255, green: 163 / 255, blue: 184 / 255)
    }

    /// Brand accent (mystabx blue, not purple).
    var accent: Color {
        Color(red: 37 / 255, green: 99 / 255, blue: 235 / 255)
    }

    var accentSoft: Color { accent.opacity(isDark ? 0.18 : 0.12) }

    var live: Color {
        Color(red: 34 / 255, green: 197 / 255, blue: 94 / 255)
    }

    /// 涨（国内期货惯例：红）
    var up: Color {
        Color(red: 239 / 255, green: 68 / 255, blue: 68 / 255)
    }

    /// 跌（国内期货惯例：绿）
    var down: Color {
        Color(red: 16 / 255, green: 185 / 255, blue: 129 / 255)
    }

    func change(_ value: Double) -> Color {
        if value > 0 { return up }
        if value < 0 { return down }
        return secondaryText
    }
}

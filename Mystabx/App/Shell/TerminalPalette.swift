//
//  TerminalPalette.swift
//  mystabx
//
//  Fincept-inspired terminal chrome — deep charcoal/navy (not pure black),
//  muted orange select, softened 红涨绿跌. Keep square hit targets in shell.
//

import SwiftUI

struct TerminalPalette {
    let isDark: Bool

    /// Deep charcoal-navy canvas (avoid pure #000).
    var canvas: Color {
        isDark
            ? Color(red: 11 / 255, green: 15 / 255, blue: 20 / 255)
            : Color(red: 241 / 255, green: 245 / 255, blue: 249 / 255)
    }

    var panel: Color {
        isDark
            ? Color(red: 18 / 255, green: 24 / 255, blue: 32 / 255)
            : Color.white
    }

    var panelElevated: Color {
        isDark
            ? Color(red: 26 / 255, green: 34 / 255, blue: 45 / 255)
            : Color(red: 248 / 255, green: 250 / 255, blue: 252 / 255)
    }

    var border: Color {
        isDark
            ? Color(red: 42 / 255, green: 52 / 255, blue: 66 / 255)
            : Color(red: 203 / 255, green: 213 / 255, blue: 225 / 255)
    }

    var hairline: Color {
        isDark
            ? Color.white.opacity(0.07)
            : Color.black.opacity(0.06)
    }

    var primaryText: Color {
        isDark
            ? Color(red: 220 / 255, green: 226 / 255, blue: 232 / 255)
            : Color(red: 15 / 255, green: 23 / 255, blue: 42 / 255)
    }

    var secondaryText: Color {
        isDark
            ? Color(red: 148 / 255, green: 160 / 255, blue: 174 / 255)
            : Color(red: 100 / 255, green: 116 / 255, blue: 139 / 255)
    }

    var mutedText: Color {
        isDark
            ? Color(red: 110 / 255, green: 122 / 255, blue: 136 / 255)
            : Color(red: 148 / 255, green: 163 / 255, blue: 184 / 255)
    }

    /// Muted Fincept orange — selected chrome only (not full card headers).
    var accent: Color {
        Color(red: 196 / 255, green: 132 / 255, blue: 58 / 255)
    }

    var accentSoft: Color { accent.opacity(isDark ? 0.16 : 0.12) }

    /// Brand blue (AppIcon) — wordmark.
    var brand: Color { Color.accentColor }

    /// LIVE — softened green.
    var live: Color {
        Color(red: 56 / 255, green: 158 / 255, blue: 98 / 255)
    }

    /// LOGOUT stroke / 涨 — softened red.
    var up: Color {
        Color(red: 196 / 255, green: 92 / 255, blue: 92 / 255)
    }

    /// 跌 — softened green.
    var down: Color {
        Color(red: 62 / 255, green: 148 / 255, blue: 118 / 255)
    }

    var chromeRadius: CGFloat { 0 }

    func change(_ value: Double) -> Color {
        if value > 0 { return up }
        if value < 0 { return down }
        return secondaryText
    }
}

//
//  AppThemeController.swift
//  mystabx
//
//  Login / shell theme preference (light | dark), persisted in UserDefaults.
//  Mirrors historical Vue `ui/src/stores/theme.ts` @ 2f2506c (key mystabx_theme).
//

import SwiftUI
import Observation

enum AppThemeMode: String, CaseIterable, Identifiable {
    case light
    case dark

    var id: String { rawValue }

    var colorScheme: ColorScheme {
        switch self {
        case .light: return .light
        case .dark: return .dark
        }
    }

    var toggleHelp: String {
        switch self {
        case .light: return "切换深色模式"
        case .dark: return "切换浅色模式"
        }
    }

    var toggleSystemImage: String {
        switch self {
        case .light: return "moon.fill"
        case .dark: return "sun.max.fill"
        }
    }
}

@Observable
final class AppThemeController {
    private static let storageKey = "mystabx_theme"

    var mode: AppThemeMode {
        didSet {
            UserDefaults.standard.set(mode.rawValue, forKey: Self.storageKey)
        }
    }

    init() {
        if let raw = UserDefaults.standard.string(forKey: Self.storageKey),
           let saved = AppThemeMode(rawValue: raw) {
            mode = saved
        } else {
            mode = .dark
        }
    }

    func toggle() {
        mode = mode == .dark ? .light : .dark
    }
}

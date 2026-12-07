//
//  RootView.swift
//  mystabx
//
//  Cold start → LoginView; success → Fincept-style Dashboard ContentView
//  (frameless chrome + traffic lights kept).
//

import SwiftUI

struct RootView: View {
    @State private var session = AuthSessionController()
    @State private var theme = AppThemeController()

    var body: some View {
        Group {
            if session.isAuthenticated {
                ContentView()
                    .environment(session)
                    .preferredColorScheme(theme.mode.colorScheme)
                    // Same frameless chrome as login: transparent titlebar, traffic lights remain.
                    .background(LoginWindowChrome(enabled: true).frame(width: 0, height: 0))
            } else {
                LoginView(session: session, theme: theme)
            }
        }
        .environment(theme)
        .frame(minWidth: 1180, minHeight: 720)
    }
}

#Preview {
    RootView()
}

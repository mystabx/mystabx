//
//  RootView.swift
//  mystabx
//
//  Cold start → LoginView; success → main shell (ContentView).
//

import SwiftUI

struct RootView: View {
    @State private var session = AuthSessionController()

    var body: some View {
        Group {
            if session.isAuthenticated {
                ContentView()
                    .environment(session)
            } else {
                LoginView(session: session)
            }
        }
        .frame(minWidth: 960, minHeight: 640)
    }
}

#Preview {
    RootView()
}

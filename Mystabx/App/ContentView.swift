//
//  ContentView.swift
//  mystabx
//
//  Post-login main shell: Fincept-mapped Dashboard home (demo data).
//

import SwiftUI

struct ContentView: View {
    var body: some View {
        DashboardShellView()
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .ignoresSafeArea()
    }
}

#Preview {
    ContentView()
        .environment(AuthSessionController())
        .environment(AppThemeController())
}

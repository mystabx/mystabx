//
//  ContentView.swift
//  mystabx
//
//  Post-login main shell entry: sidebar menu + placeholder content.
//

import SwiftUI

struct ContentView: View {
    var body: some View {
        MainShellView()
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .ignoresSafeArea()
    }
}

#Preview {
    ContentView()
        .environment(AuthSessionController())
        .environment(AppThemeController())
}

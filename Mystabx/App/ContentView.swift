//
//  ContentView.swift
//  mystabx
//
//  Post-login main shell: blank canvas; minimal route state for future chrome.
//  Fincept top-bar / sidebar shell work is paused.
//

import SwiftUI

struct ContentView: View {
    /// Reserved navigation state for a future main shell (sidebar / tabs / etc.).
    private enum MainRoute: Hashable {
        case home
    }

    @State private var route: MainRoute = .home

    var body: some View {
        // No visible text or controls; route enum kept for later shell wiring.
        Group {
            switch route {
            case .home:
                Color.clear
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .ignoresSafeArea()
    }
}

#Preview {
    ContentView()
}

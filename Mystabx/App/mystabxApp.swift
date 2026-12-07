//
//  mystabxApp.swift
//  mystabx
//
//  Created by x on 12/7/26.
//

import SwiftUI
import CoreData

@main
struct mystabxApp: App {
    let persistenceController = PersistenceController.shared

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(\.managedObjectContext, persistenceController.container.viewContext)
        }
        .defaultSize(width: 1280, height: 800)
        .windowStyle(.hiddenTitleBar)
    }
}

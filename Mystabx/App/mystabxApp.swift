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
            ContentView()
                .environment(\.managedObjectContext, persistenceController.container.viewContext)
        }
    }
}

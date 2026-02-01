//
//  LifeChangeApp.swift
//  LifeChange
//
//  Created by Noam Pinard on 01/02/2026.
//

import SwiftUI

@main
struct LifeChangeApp: App {
    let persistenceController = PersistenceController.shared

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(\.managedObjectContext, persistenceController.container.viewContext)
        }
    }
}

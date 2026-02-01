import SwiftUI

@main
struct LifeChangeApp: App {
    @StateObject private var environment = AppEnvironment()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(\.managedObjectContext, environment.persistence.container.viewContext)
                .environmentObject(environment)
        }
    }
}

import SwiftUI

struct RootView: View {
    var body: some View {
        TabView {
            HistoryView(mode: .today)
                .tabItem { Label("Aujourd'hui", systemImage: "calendar") }

            BarcodeScanView()
                .tabItem { Label("Scanner", systemImage: "barcode.viewfinder") }

            MealCaptureView()
                .tabItem { Label("Plat", systemImage: "camera") }

            FridgeListView()
                .tabItem { Label("Frigo", systemImage: "tray.full") }

            StatsView()
                .tabItem { Label("Stats", systemImage: "chart.bar") }
        }
    }
}

import SwiftUI
import CoreData

struct StatsView: View {
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \Meal.date, ascending: false)]
    ) private var meals: FetchedResults<Meal>

    var body: some View {
        NavigationView {
            VStack(alignment: .leading, spacing: 16) {
                StatCard(title: "Moyenne kcal / 7 jours", value: averageKcal(days: 7))
                StatCard(title: "Moyenne kcal / 30 jours", value: averageKcal(days: 30))

                Spacer()
            }
            .padding()
            .navigationTitle("Stats")
            .toolbar {
                NavigationLink {
                    SettingsView()
                } label: {
                    Image(systemName: "gearshape")
                }
            }
        }
    }

    private func averageKcal(days: Int) -> String {
        let calendar = Calendar.current
        let cutoff = calendar.date(byAdding: .day, value: -days + 1, to: Date()) ?? Date()
        let filtered = meals.filter { $0.date >= cutoff }
        let totals = filtered.compactMap { $0.totals?.energyKcal }
        guard !totals.isEmpty else { return "—" }
        let average = totals.reduce(0, +) / Double(totals.count)
        return String(format: "%.0f", average)
    }
}

struct StatCard: View {
    let title: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
            Text(value)
                .font(.title2)
                .fontWeight(.bold)
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.thinMaterial)
        .cornerRadius(12)
    }
}

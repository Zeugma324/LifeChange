import SwiftUI
import CoreData

struct HistoryView: View {
    enum Mode {
        case today
        case all
    }

    let mode: Mode

    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \Meal.date, ascending: false)]
    ) private var meals: FetchedResults<Meal>

    var body: some View {
        NavigationStack {
            List {
                ForEach(filteredMeals, id: \.objectID) { meal in
                    NavigationLink {
                        MealDetailView(meal: meal)
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(meal.title ?? meal.categoryName ?? "Repas")
                                .font(.headline)
                            Text(formattedDate(meal.date))
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        .padding(.vertical, 6)
                        .padding(.horizontal, 8)
                        .liquidGlassCard(cornerRadius: 14)
                    }
                    .listRowBackground(Color.clear)
                }
            }
            .navigationTitle(mode == .today ? "Aujourd'hui" : "Historique")
            .scrollContentBackground(.hidden)
            .liquidGlassPage()
        }
    }

    private var filteredMeals: [Meal] {
        switch mode {
        case .today:
            let calendar = Calendar.current
            return meals.filter { calendar.isDateInToday($0.date) }
        case .all:
            return Array(meals)
        }
    }

    private func formattedDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
}

struct MealDetailView: View {
    let meal: Meal

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let totals = meal.totals {
                Text("kcal: \(String(format: "%.0f", totals.energyKcal))")
                Text("Protéines: \(String(format: "%.1f", totals.proteinG)) g")
                Text("Glucides: \(String(format: "%.1f", totals.carbsG)) g")
                Text("Lipides: \(String(format: "%.1f", totals.fatG)) g")
            }

            let items = meal.items ?? []
            if !items.isEmpty {
                Divider()
                ForEach(Array(items), id: \.objectID) { item in
                    Text("• \(item.label)")
                }
            }

            Spacer()
        }
        .padding()
        .navigationTitle("Détail repas")
        .liquidGlassPage()
    }
}

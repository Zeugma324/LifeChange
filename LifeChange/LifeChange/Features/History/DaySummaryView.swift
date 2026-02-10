import SwiftUI

struct DayTotals {
    var energyKcal: Double
    var proteinG: Double
    var carbsG: Double
    var fatG: Double
    var fiberG: Double
    var sugarsG: Double
    var saltG: Double
    var isIncomplete: Bool

    static func from(meals: [Meal]) -> DayTotals? {
        var totals = DayTotals(
            energyKcal: 0,
            proteinG: 0,
            carbsG: 0,
            fatG: 0,
            fiberG: 0,
            sugarsG: 0,
            saltG: 0,
            isIncomplete: false
        )
        var hasData = false

        for meal in meals {
            guard let mealTotals = meal.totals else {
                totals.isIncomplete = true
                continue
            }
            hasData = true
            totals.energyKcal += mealTotals.energyKcal
            totals.proteinG += mealTotals.proteinG
            totals.carbsG += mealTotals.carbsG
            totals.fatG += mealTotals.fatG
            totals.fiberG += mealTotals.fiberG
            totals.sugarsG += mealTotals.sugarsG
            totals.saltG += mealTotals.saltG
            if mealTotals.isIncomplete || meal.isIncomplete {
                totals.isIncomplete = true
            }
        }

        return hasData ? totals : nil
    }
}

struct DaySummaryCard: View {
    let totals: DayTotals?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Total de la journee")
                .font(.caption)
                .foregroundColor(.secondary)
            if let totals {
                Text("\(Int(totals.energyKcal)) kcal")
                    .font(.system(.title2, design: .rounded))
                    .fontWeight(.bold)
                Text("P \(Int(totals.proteinG))g  •  G \(Int(totals.carbsG))g  •  L \(Int(totals.fatG))g")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            } else {
                Text("—")
                    .font(.title2)
                    .fontWeight(.bold)
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .liquidGlassCard(cornerRadius: 18)
        .padding(.horizontal)
        .padding(.vertical, 6)
    }
}

struct DaySummaryDetailView: View {
    let meals: [Meal]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if let totals = DayTotals.from(meals: meals) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Total")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text("\(Int(totals.energyKcal)) kcal")
                            .font(.system(.largeTitle, design: .rounded))
                            .fontWeight(.bold)
                        if totals.isIncomplete {
                            Text("Certaines valeurs sont incompletes")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }

                    MacroDistributionView(totals: totals)
                        .padding()
                        .liquidGlassCard(cornerRadius: 18)

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Details")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text("Proteines: \(Int(totals.proteinG)) g")
                        Text("Glucides: \(Int(totals.carbsG)) g")
                        Text("Lipides: \(Int(totals.fatG)) g")
                        Text("Fibres: \(Int(totals.fiberG)) g")
                        Text("Sucres: \(Int(totals.sugarsG)) g")
                        Text("Sel: \(Int(totals.saltG)) g")
                    }
                    .font(.subheadline)
                    .padding()
                    .liquidGlassCard(cornerRadius: 18)
                } else {
                    Text("Aucune donnee pour aujourd'hui.")
                        .foregroundColor(.secondary)
                }
            }
            .padding()
        }
        .navigationTitle("Repartition")
        .navigationBarTitleDisplayMode(.inline)
        .scrollContentBackground(.hidden)
        .liquidGlassPage()
    }
}

private struct MacroDistributionView: View {
    let totals: DayTotals

    private var proteinKcal: Double { totals.proteinG * 4 }
    private var carbsKcal: Double { totals.carbsG * 4 }
    private var fatKcal: Double { totals.fatG * 9 }
    private var totalKcal: Double { max(proteinKcal + carbsKcal + fatKcal, 0.01) }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Repartition des macronutriments")
                .font(.caption)
                .foregroundColor(.secondary)

            GeometryReader { proxy in
                let width = proxy.size.width
                HStack(spacing: 0) {
                    Color.blue
                        .frame(width: width * (proteinKcal / totalKcal))
                    Color.orange
                        .frame(width: width * (carbsKcal / totalKcal))
                    Color.pink
                        .frame(width: width * (fatKcal / totalKcal))
                }
                .frame(height: 16)
                .clipShape(RoundedRectangle(cornerRadius: 8))
            }
            .frame(height: 16)

            HStack {
                legend(color: .blue, label: "Proteines")
                legend(color: .orange, label: "Glucides")
                legend(color: .pink, label: "Lipides")
            }
            .font(.caption)
        }
    }

    private func legend(color: Color, label: String) -> some View {
        HStack(spacing: 6) {
            color
                .frame(width: 10, height: 10)
                .cornerRadius(2)
            Text(label)
        }
    }
}

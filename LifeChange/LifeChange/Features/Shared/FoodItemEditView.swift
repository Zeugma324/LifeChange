import SwiftUI
import CoreData

struct FoodItemEditView: View {
    @EnvironmentObject private var env: AppEnvironment
    @Environment(\.managedObjectContext) private var context
    @Environment(\.dismiss) private var dismiss

    @ObservedObject var foodItem: FoodItem

    @State private var name: String
    @State private var brand: String

    @State private var energyKj: String
    @State private var energyKcal: String
    @State private var fatG: String
    @State private var carbsG: String
    @State private var proteinG: String
    @State private var fiberG: String
    @State private var sugarsG: String
    @State private var saltG: String
    @State private var sodiumG: String

    @State private var errorMessage: String?

    init(foodItem: FoodItem) {
        self.foodItem = foodItem
        let nutriments = foodItem.nutriments

        _name = State(initialValue: foodItem.name)
        _brand = State(initialValue: foodItem.brand ?? "")
        _energyKj = State(initialValue: Self.format(nutriments["energy-kj_100g"]))
        _energyKcal = State(initialValue: Self.format(nutriments["energy-kcal_100g"]))
        _fatG = State(initialValue: Self.format(nutriments["fat_100g"]))
        _carbsG = State(initialValue: Self.format(nutriments["carbohydrates_100g"]))
        _proteinG = State(initialValue: Self.format(nutriments["proteins_100g"]))
        _fiberG = State(initialValue: Self.format(nutriments["fiber_100g"]))
        _sugarsG = State(initialValue: Self.format(nutriments["sugars_100g"]))
        _saltG = State(initialValue: Self.format(nutriments["salt_100g"]))
        _sodiumG = State(initialValue: Self.format(nutriments["sodium_100g"]))
    }

    var body: some View {
        Form {
            Section(header: Text("Produit")) {
                TextField("Nom", text: $name)
                TextField("Marque", text: $brand)
            }

            Section(header: Text("Nutriments / 100g")) {
                nutrientField("Energie kJ", text: $energyKj)
                nutrientField("Energie kcal", text: $energyKcal)
                nutrientField("Lipides (g)", text: $fatG)
                nutrientField("Glucides (g)", text: $carbsG)
                nutrientField("Proteines (g)", text: $proteinG)
                nutrientField("Fibres (g)", text: $fiberG)
                nutrientField("Sucres (g)", text: $sugarsG)
                nutrientField("Sel (g)", text: $saltG)
                nutrientField("Sodium (g)", text: $sodiumG)
            }

            if let errorMessage {
                Section {
                    Text(errorMessage)
                        .foregroundColor(.red)
                }
            }
        }
        .navigationTitle("Modifier")
        .navigationBarTitleDisplayMode(.inline)
        .scrollContentBackground(.hidden)
        .liquidGlassPage()
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Enregistrer") {
                    save()
                }
            }
        }
    }

    private func nutrientField(_ label: String, text: Binding<String>) -> some View {
        TextField(label, text: text)
            .keyboardType(.decimalPad)
    }

    private func save() {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else {
            errorMessage = "Le nom est requis."
            return
        }

        var nutriments = foodItem.nutriments
        set(&nutriments, key: "energy-kj_100g", value: energyKj)
        set(&nutriments, key: "energy-kcal_100g", value: energyKcal)
        set(&nutriments, key: "fat_100g", value: fatG)
        set(&nutriments, key: "carbohydrates_100g", value: carbsG)
        set(&nutriments, key: "proteins_100g", value: proteinG)
        set(&nutriments, key: "fiber_100g", value: fiberG)
        set(&nutriments, key: "sugars_100g", value: sugarsG)
        set(&nutriments, key: "salt_100g", value: saltG)
        set(&nutriments, key: "sodium_100g", value: sodiumG)

        foodItem.name = trimmedName
        foodItem.brand = brand.trimmingCharacters(in: .whitespacesAndNewlines)
        foodItem.nutrimentsJSON = JSONUtils.data(from: nutriments) ?? Data()
        foodItem.updatedAt = Date()

        MealTotalsHelper.updateTotals(for: foodItem, env: env)

        do {
            try context.save()
            dismiss()
        } catch {
            errorMessage = "Impossible d'enregistrer."
        }
    }

    private func set(_ nutriments: inout [String: Any], key: String, value: String) {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            nutriments.removeValue(forKey: key)
            return
        }
        if let number = Self.parseNumber(trimmed) {
            nutriments[key] = number
        } else {
            nutriments.removeValue(forKey: key)
        }
    }

    private static func parseNumber(_ text: String) -> Double? {
        let cleaned = text.replacingOccurrences(of: ",", with: ".")
        return Double(cleaned)
    }

    private static func format(_ value: Any?) -> String {
        guard let number = JSONUtils.doubleValue(value) else { return "" }
        return String(format: "%.2f", number)
    }
}

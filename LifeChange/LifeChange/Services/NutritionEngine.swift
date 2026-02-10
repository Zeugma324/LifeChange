import Foundation

final class NutritionEngine {
    func standardNutrients(
        raw: [String: Any],
        estimated: [String: Any]?,
        useEstimated: Bool
    ) -> StandardNutrients {
        var values = StandardNutrients()

        func value(_ key: String) -> Double? {
            if let rawValue = JSONUtils.doubleValue(raw[key]) { return rawValue }
            if useEstimated, let estimated, let estimatedValue = JSONUtils.doubleValue(estimated[key]) {
                return estimatedValue
            }
            return nil
        }

        func firstValue(_ keys: [String]) -> Double? {
            for key in keys {
                if let found = value(key) { return found }
            }
            return nil
        }

        if let kcal = firstValue(["energy-kcal_100g", "energy-kcal", "energy-kcal_value"]) {
            values.energyKcal = kcal
        } else if let kj = firstValue(["energy-kj_100g", "energy-kj", "energy_100g", "energy"]) {
            values.energyKcal = kj * 0.239005736
        }

        values.proteinG = value("proteins_100g")
        values.carbsG = value("carbohydrates_100g")
        values.fatG = value("fat_100g")
        values.fiberG = value("fiber_100g")
        values.sugarsG = value("sugars_100g")

        if let salt = value("salt_100g") {
            values.saltG = salt
        } else if let sodium = value("sodium_100g") {
            values.saltG = sodium * 2.5
        }

        return values
    }

    func totals(for items: [(nutrientsPer100g: StandardNutrients, grams: Double?)]) -> MealTotals {
        var totals = MealTotals(
            energyKcal: 0,
            proteinG: 0,
            carbsG: 0,
            fatG: 0,
            fiberG: 0,
            sugarsG: 0,
            saltG: 0,
            isIncomplete: false
        )

        for item in items {
            guard let grams = item.grams else {
                totals.isIncomplete = true
                continue
            }

            let factor = grams / 100.0
            let nutrients = item.nutrientsPer100g

            if let energy = nutrients.energyKcal { totals.energyKcal += energy * factor } else { totals.isIncomplete = true }
            if let protein = nutrients.proteinG { totals.proteinG += protein * factor } else { totals.isIncomplete = true }
            if let carbs = nutrients.carbsG { totals.carbsG += carbs * factor } else { totals.isIncomplete = true }
            if let fat = nutrients.fatG { totals.fatG += fat * factor } else { totals.isIncomplete = true }
            if let fiber = nutrients.fiberG { totals.fiberG += fiber * factor } else { totals.isIncomplete = true }
            if let sugars = nutrients.sugarsG { totals.sugarsG += sugars * factor } else { totals.isIncomplete = true }
            if let salt = nutrients.saltG { totals.saltG += salt * factor } else { totals.isIncomplete = true }
        }

        return totals
    }
}

import Foundation
import CoreData

enum MealTotalsHelper {
    static func updateTotals(for meal: Meal, env: AppEnvironment) {
        let items = Array(meal.items ?? []).filter { !$0.isDeleted }
        var nutrientItems: [(StandardNutrients, Double?)] = []
        var portionItems: [StandardNutrients] = []

        for item in items {
            if let linked = item.linkedFoodItem {
                let nutrients = env.nutritionEngine.standardNutrients(
                    raw: linked.nutriments,
                    estimated: linked.nutrimentsEstimated,
                    useEstimated: env.settings.useEstimatedNutrients
                )
                nutrientItems.append((nutrients, item.quantityGramsValue))
            } else if let fallback = item.fallbackNutrients {
                if let grams = item.quantityGramsValue {
                    nutrientItems.append((fallback, grams))
                } else {
                    portionItems.append(fallback)
                }
            }
        }

        var totals = env.nutritionEngine.totals(for: nutrientItems)
        for portion in portionItems {
            if let energy = portion.energyKcal { totals.energyKcal += energy } else { totals.isIncomplete = true }
            if let protein = portion.proteinG { totals.proteinG += protein } else { totals.isIncomplete = true }
            if let carbs = portion.carbsG { totals.carbsG += carbs } else { totals.isIncomplete = true }
            if let fat = portion.fatG { totals.fatG += fat } else { totals.isIncomplete = true }
            if let fiber = portion.fiberG { totals.fiberG += fiber } else { totals.isIncomplete = true }
            if let sugars = portion.sugarsG { totals.sugarsG += sugars } else { totals.isIncomplete = true }
            if let salt = portion.saltG { totals.saltG += salt } else { totals.isIncomplete = true }
        }
        meal.isIncomplete = totals.isIncomplete
        meal.totalsJSON = try? JSONEncoder().encode(totals)
    }

    static func updateTotals(for foodItem: FoodItem, env: AppEnvironment) {
        let mealItems = Array(foodItem.linkedMealItems ?? []).filter { !$0.isDeleted }
        let meals = Set(mealItems.map { $0.meal })
        for meal in meals {
            updateTotals(for: meal, env: env)
        }
    }
}

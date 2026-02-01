import Foundation

struct StandardNutrients: Codable, Equatable {
    var energyKcal: Double?
    var proteinG: Double?
    var carbsG: Double?
    var fatG: Double?
    var fiberG: Double?
    var sugarsG: Double?
    var saltG: Double?

    var isIncomplete: Bool {
        [energyKcal, proteinG, carbsG, fatG, fiberG, sugarsG, saltG].contains(where: { $0 == nil })
    }
}

struct MealTotals: Codable, Equatable {
    var energyKcal: Double
    var proteinG: Double
    var carbsG: Double
    var fatG: Double
    var fiberG: Double
    var sugarsG: Double
    var saltG: Double
    var isIncomplete: Bool
}

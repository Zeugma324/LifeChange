import Foundation

struct NutrientRate: Codable, Equatable {
    var energyKcalPerG: Double?
    var proteinPerG: Double?
    var carbsPerG: Double?
    var fatPerG: Double?

    init(energyKcalPerG: Double?, proteinPerG: Double?, carbsPerG: Double?, fatPerG: Double?) {
        self.energyKcalPerG = energyKcalPerG
        self.proteinPerG = proteinPerG
        self.carbsPerG = carbsPerG
        self.fatPerG = fatPerG
    }

    init?(fromPer100g base: StandardNutrients) {
        if base.energyKcal == nil && base.proteinG == nil && base.carbsG == nil && base.fatG == nil {
            return nil
        }
        energyKcalPerG = base.energyKcal.map { $0 / 100.0 }
        proteinPerG = base.proteinG.map { $0 / 100.0 }
        carbsPerG = base.carbsG.map { $0 / 100.0 }
        fatPerG = base.fatG.map { $0 / 100.0 }
    }

    init?(fromTextsAt grams: Double, kcalText: String, proteinText: String, carbsText: String, fatText: String) {
        guard grams > 0 else { return nil }
        let kcal = Self.parseNumber(kcalText)
        let protein = Self.parseNumber(proteinText)
        let carbs = Self.parseNumber(carbsText)
        let fat = Self.parseNumber(fatText)
        if kcal == nil && protein == nil && carbs == nil && fat == nil { return nil }
        energyKcalPerG = kcal.map { $0 / grams }
        proteinPerG = protein.map { $0 / grams }
        carbsPerG = carbs.map { $0 / grams }
        fatPerG = fat.map { $0 / grams }
    }

    var isZero: Bool {
        let values = [energyKcalPerG, proteinPerG, carbsPerG, fatPerG]
        let nonNil = values.compactMap { $0 }
        guard !nonNil.isEmpty else { return true }
        return nonNil.allSatisfy { abs($0) < 0.0001 }
    }

    var isEmpty: Bool {
        energyKcalPerG == nil && proteinPerG == nil && carbsPerG == nil && fatPerG == nil
    }

    func portion(for grams: Double) -> StandardNutrients {
        StandardNutrients(
            energyKcal: energyKcalPerG.map { $0 * grams },
            proteinG: proteinPerG.map { $0 * grams },
            carbsG: carbsPerG.map { $0 * grams },
            fatG: fatPerG.map { $0 * grams },
            fiberG: nil,
            sugarsG: nil,
            saltG: nil
        )
    }

    func per100g() -> StandardNutrients {
        StandardNutrients(
            energyKcal: energyKcalPerG.map { $0 * 100.0 },
            proteinG: proteinPerG.map { $0 * 100.0 },
            carbsG: carbsPerG.map { $0 * 100.0 },
            fatG: fatPerG.map { $0 * 100.0 },
            fiberG: nil,
            sugarsG: nil,
            saltG: nil
        )
    }

    private static func parseNumber(_ text: String) -> Double? {
        let cleaned = text.replacingOccurrences(of: ",", with: ".")
        return Double(cleaned)
    }
}

extension StandardNutrients {
    var hasAnyPositiveMacro: Bool {
        (energyKcal ?? 0) > 0 || (proteinG ?? 0) > 0 || (carbsG ?? 0) > 0 || (fatG ?? 0) > 0
    }
}

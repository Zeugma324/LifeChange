import Foundation

struct LLMMealAnalysis: Codable {
    var dishTitle: String?
    var items: [LLMMealItem]
    var warnings: [String]?
}

struct LLMMealItem: Codable {
    var name: String
    var confidence: Double
    var quantityG: Double?
    var quantityConfidence: Double
    var fridgeMatchSuggestion: LLMFridgeMatchSuggestion?
    var notes: String?
}

struct LLMMealAnalysisPayload: Codable {
    var dishTitle: String?
    var items: [LLMMealItemPayload]?
    var warnings: [String]?
}

struct LLMMealItemPayload: Codable {
    var name: String?
    var confidence: FlexibleDouble?
    var quantityG: FlexibleDouble?
    var quantityConfidence: FlexibleDouble?
    var fridgeMatchSuggestion: LLMFridgeMatchSuggestion?
    var notes: String?
}

struct LLMMealEstimate: Codable {
    var dishTitle: String?
    var items: [LLMMealEstimateItem]
    var totals: MealTotals
}

struct LLMMealEstimateItem: Codable {
    var name: String
    var quantityG: Double?
    var energyKcal: Double?
    var proteinG: Double?
    var carbsG: Double?
    var fatG: Double?
    var fiberG: Double?
    var sugarsG: Double?
    var saltG: Double?
}

struct LLMMealEstimatePayload: Codable {
    var dishTitle: String?
    var items: [LLMMealEstimateItemPayload]?
    var totals: LLMMealTotalsPayload?
}

struct LLMMealEstimateItemPayload: Codable {
    var name: String
    var quantityG: FlexibleDouble?
    var energyKcal: FlexibleDouble?
    var proteinG: FlexibleDouble?
    var carbsG: FlexibleDouble?
    var fatG: FlexibleDouble?
    var fiberG: FlexibleDouble?
    var sugarsG: FlexibleDouble?
    var saltG: FlexibleDouble?
}

struct LLMMealTotalsPayload: Codable {
    var energyKcal: FlexibleDouble?
    var proteinG: FlexibleDouble?
    var carbsG: FlexibleDouble?
    var fatG: FlexibleDouble?
    var fiberG: FlexibleDouble?
    var sugarsG: FlexibleDouble?
    var saltG: FlexibleDouble?
    var isIncomplete: Bool?
}

struct FlexibleDouble: Codable {
    var value: Double?

    init(_ value: Double?) {
        self.value = value
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let doubleValue = try? container.decode(Double.self) {
            value = doubleValue
            return
        }
        if let intValue = try? container.decode(Int.self) {
            value = Double(intValue)
            return
        }
        if let stringValue = try? container.decode(String.self) {
            let replaced = stringValue.replacingOccurrences(of: ",", with: ".")
            let cleaned = replaced.filter { ("0"..."9").contains($0) || $0 == "." || $0 == "-" }
            value = Double(cleaned)
            return
        }
        if container.decodeNil() {
            value = nil
            return
        }
        value = nil
    }
}

struct LLMFridgeMatchSuggestion: Codable {
    var suggestedFoodItemId: UUID?
    var matchType: FridgeMatchType
    var reason: String?
}

struct LLMNutritionExtraction: Codable {
    var productName: String?
    var nutritionBasis: String
    var servingSizeG: Double?
    var nutrientsPer100g: LLMNutrientsPer100g
    var rawText: String?
    var confidence: Double
    var needsUserReview: Bool
}

struct LLMNutrientsPer100g: Codable {
    var energyKj: Double?
    var energyKcal: Double?
    var fatG: Double?
    var carbsG: Double?
    var proteinG: Double?
    var fiberG: Double?
    var sugarsG: Double?
    var saltG: Double?
    var sodiumG: Double?
}

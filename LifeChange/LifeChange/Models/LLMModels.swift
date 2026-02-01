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

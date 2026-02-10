import Foundation

enum FoodSourceType: String, Codable {
    case off
    case custom
    case manual
}

enum QuantitySource: String, Codable {
    case user
    case llmEstimate = "llm_estimate"
    case unknown
}

enum MatchStatus: String, Codable {
    case pending
    case confirmed
}

enum FridgeMatchType: String, Codable {
    case exact
    case partial
    case none
}

enum AppTab: String, CaseIterable {
    case today
    case meal
    case fridge
    case stats
}

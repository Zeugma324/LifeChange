import Foundation

struct FoodMatchSuggestion {
    let foodItem: FoodItem
    let matchType: FridgeMatchType
    let score: Double
    let reason: String
}

final class FoodMatcher {
    func suggestMatch(for query: String, in items: [FoodItem]) -> FoodMatchSuggestion? {
        let normalizedQuery = normalize(query)
        guard !normalizedQuery.isEmpty else { return nil }

        var best: FoodMatchSuggestion?
        for item in items {
            let candidate = normalize(item.displayName)
            guard !candidate.isEmpty else { continue }
            let score = jaccardSimilarity(normalizedQuery, candidate)
            if score <= 0 { continue }

            let matchType: FridgeMatchType = score > 0.85 ? .exact : .partial
            let reason = "Similarity score \(String(format: "%.2f", score))"
            if best == nil || score > (best?.score ?? 0) {
                best = FoodMatchSuggestion(foodItem: item, matchType: matchType, score: score, reason: reason)
            }
        }

        return best
    }

    private func normalize(_ text: String) -> String {
        text
            .lowercased()
            .replacingOccurrences(of: "[^a-z0-9\\s]", with: " ", options: .regularExpression)
            .split(separator: " ")
            .filter { $0.count > 1 }
            .joined(separator: " ")
    }

    private func jaccardSimilarity(_ lhs: String, _ rhs: String) -> Double {
        let lhsTokens = Set(lhs.split(separator: " "))
        let rhsTokens = Set(rhs.split(separator: " "))
        guard !lhsTokens.isEmpty, !rhsTokens.isEmpty else { return 0 }
        let intersection = lhsTokens.intersection(rhsTokens).count
        let union = lhsTokens.union(rhsTokens).count
        return Double(intersection) / Double(union)
    }
}

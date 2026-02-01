import Foundation

protocol LLMClient {
    func analyzeMealPhoto(imageData: Data) async throws -> LLMMealAnalysis
    func extractNutritionLabel(imageData: Data) async throws -> LLMNutritionExtraction
}

enum LLMError: Error {
    case notConfigured
    case invalidResponse
    case networkError
}

final class GeminiLLMClient: LLMClient {
    private let apiKeyProvider: () -> String?

    init(apiKeyProvider: @escaping () -> String?) {
        self.apiKeyProvider = apiKeyProvider
    }

    func analyzeMealPhoto(imageData: Data) async throws -> LLMMealAnalysis {
        guard apiKeyProvider() != nil else { throw LLMError.notConfigured }
        throw LLMError.notConfigured
    }

    func extractNutritionLabel(imageData: Data) async throws -> LLMNutritionExtraction {
        guard apiKeyProvider() != nil else { throw LLMError.notConfigured }
        throw LLMError.notConfigured
    }
}

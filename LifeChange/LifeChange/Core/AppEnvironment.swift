import Foundation
import CoreData

final class AppEnvironment: ObservableObject {
    let persistence: PersistenceController
    let settings: SettingsStore
    let keychain: KeychainStore
    let openFoodFacts: OpenFoodFactsClient
    let nutritionEngine: NutritionEngine
    let foodMatcher: FoodMatcher
    let llmClient: LLMClient
    let fileStore: LocalFileStore
    @Published var selectedTab: AppTab = .today

    init() {
        self.persistence = PersistenceController.shared
        self.settings = SettingsStore()
        self.keychain = KeychainStore()
        self.nutritionEngine = NutritionEngine()
        self.foodMatcher = FoodMatcher()
        self.fileStore = LocalFileStore()

        let productLimiter = RateLimiter(minimumInterval: 0.8)
        let searchLimiter = RateLimiter(minimumInterval: 1.2)
        self.openFoodFacts = OpenFoodFactsClient(
            productLimiter: productLimiter,
            searchLimiter: searchLimiter,
            userAgent: AppConstants.userAgent
        )

        self.llmClient = GeminiLLMClient(apiKeyProvider: { [weak keychain] in
            keychain?.get(.llmApiKey)
        })
    }
}

import Foundation

final class SettingsStore: ObservableObject {
    private enum Keys {
        static let enableOFFSearch = "settings.enableOFFSearch"
        static let useEstimatedNutrients = "settings.useEstimatedNutrients"
        static let enableV0Fallback = "settings.enableV0Fallback"
        static let llmProvider = "settings.llmProvider"
    }

    private let defaults: UserDefaults

    @Published var enableOFFSearch: Bool { didSet { defaults.set(enableOFFSearch, forKey: Keys.enableOFFSearch) } }
    @Published var useEstimatedNutrients: Bool { didSet { defaults.set(useEstimatedNutrients, forKey: Keys.useEstimatedNutrients) } }
    @Published var enableV0Fallback: Bool { didSet { defaults.set(enableV0Fallback, forKey: Keys.enableV0Fallback) } }
    @Published var llmProvider: String { didSet { defaults.set(llmProvider, forKey: Keys.llmProvider) } }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        self.enableOFFSearch = defaults.object(forKey: Keys.enableOFFSearch) as? Bool ?? true
        self.useEstimatedNutrients = defaults.object(forKey: Keys.useEstimatedNutrients) as? Bool ?? true
        self.enableV0Fallback = defaults.object(forKey: Keys.enableV0Fallback) as? Bool ?? true
        self.llmProvider = defaults.string(forKey: Keys.llmProvider) ?? "gemini"
    }
}

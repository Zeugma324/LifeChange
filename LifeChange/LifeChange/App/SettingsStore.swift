import Foundation

final class SettingsStore: ObservableObject {
    @Published var enableOFFSearch: Bool = true
    @Published var enableV0Fallback: Bool = true
    @Published var useEstimatedNutrients: Bool = false
}

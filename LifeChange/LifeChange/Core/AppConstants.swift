import Foundation
import CoreGraphics

enum AppConstants {
    static let appName = "LifeChange"
    static let openFoodFactsV2Base = "https://world.openfoodfacts.net/api/v2"
    static let openFoodFactsV0Base = "https://world.openfoodfacts.org/api/v0"
    static let openFoodFactsSearchV1Base = "https://world.openfoodfacts.org/cgi/search.pl"
    static let geminiAPIBase = "https://generativelanguage.googleapis.com/v1beta"
    static let geminiModel = "gemini-2.5-pro"
    static let userAgent = "LifeChange/1.0 (iOS; contact: you@example.com)"
    static let tabBarInset: CGFloat = 120
    static let scrollBottomBuffer: CGFloat = 80
    static let mealScrollBottomBuffer: CGFloat = 88
    static let pagerEdgeSwipeWidth: CGFloat = 34
    static let pagerLeadingSwipeInset: CGFloat = 8
    static let pagerTrailingSwipeInset: CGFloat = 14
}

import Foundation
import CoreData

@objc(FoodItem)
public class FoodItem: NSManagedObject {}

@objc(Meal)
public class Meal: NSManagedObject {}

@objc(MealItem)
public class MealItem: NSManagedObject {}

@objc(Category)
public class Category: NSManagedObject {}

extension FoodItem {
    @NSManaged public var id: UUID
    @NSManaged public var sourceType: String
    @NSManaged public var barcode: String?
    @NSManaged public var name: String
    @NSManaged public var brand: String?
    @NSManaged public var imageURL: String?
    @NSManaged public var imageLocalPath: String?
    @NSManaged public var nutrimentsJSON: Data
    @NSManaged public var nutrimentsEstimatedJSON: Data?
    @NSManaged public var unitMetaJSON: Data?
    @NSManaged public var isInFridge: Bool
    @NSManaged public var usageCount: Int32
    @NSManaged public var createdAt: Date
    @NSManaged public var updatedAt: Date
    @NSManaged public var categories: Set<Category>?
    @NSManaged public var linkedMealItems: Set<MealItem>?
    @NSManaged public var suggestedMealItems: Set<MealItem>?

    @nonobjc public class func fetchRequest() -> NSFetchRequest<FoodItem> {
        NSFetchRequest<FoodItem>(entityName: "FoodItem")
    }

    var displayName: String {
        name
    }

    var nutriments: [String: Any] {
        JSONUtils.dictionary(from: nutrimentsJSON)
    }

    var nutrimentsEstimated: [String: Any] {
        JSONUtils.dictionary(from: nutrimentsEstimatedJSON)
    }
}

extension Meal {
    @NSManaged public var id: UUID
    @NSManaged public var date: Date
    @NSManaged public var title: String?
    @NSManaged public var photoLocalPath: String?
    @NSManaged public var totalsJSON: Data?
    @NSManaged public var isIncomplete: Bool
    @NSManaged public var items: Set<MealItem>?
    @NSManaged public var categories: Set<Category>?

    @nonobjc public class func fetchRequest() -> NSFetchRequest<Meal> {
        NSFetchRequest<Meal>(entityName: "Meal")
    }

    var totals: MealTotals? {
        guard let totalsJSON else { return nil }
        return try? JSONDecoder().decode(MealTotals.self, from: totalsJSON)
    }
}

extension MealItem {
    @NSManaged public var id: UUID
    @NSManaged public var label: String
    @NSManaged public var quantityGrams: Double?
    @NSManaged public var quantitySource: String
    @NSManaged public var matchStatus: String
    @NSManaged public var confidence: Double?
    @NSManaged public var fallbackName: String?
    @NSManaged public var fallbackNutrientsJSON: Data?
    @NSManaged public var meal: Meal
    @NSManaged public var linkedFoodItem: FoodItem?
    @NSManaged public var suggestedFoodItem: FoodItem?

    @nonobjc public class func fetchRequest() -> NSFetchRequest<MealItem> {
        NSFetchRequest<MealItem>(entityName: "MealItem")
    }
}

extension Category {
    @NSManaged public var id: UUID
    @NSManaged public var name: String
    @NSManaged public var sortOrder: Int32
    @NSManaged public var colorHex: String?
    @NSManaged public var foodItems: Set<FoodItem>?
    @NSManaged public var meals: Set<Meal>?

    @nonobjc public class func fetchRequest() -> NSFetchRequest<Category> {
        NSFetchRequest<Category>(entityName: "Category")
    }
}

import Foundation
import CoreData

enum ManagedObjectModel {
    static func makeModel() -> NSManagedObjectModel {
        let model = NSManagedObjectModel()

        let foodItem = NSEntityDescription()
        foodItem.name = "FoodItem"
        foodItem.managedObjectClassName = NSStringFromClass(FoodItem.self)

        let meal = NSEntityDescription()
        meal.name = "Meal"
        meal.managedObjectClassName = NSStringFromClass(Meal.self)

        let mealItem = NSEntityDescription()
        mealItem.name = "MealItem"
        mealItem.managedObjectClassName = NSStringFromClass(MealItem.self)

        let category = NSEntityDescription()
        category.name = "Category"
        category.managedObjectClassName = NSStringFromClass(Category.self)

        // FoodItem attributes
        let foodId = attribute("id", type: .UUIDAttributeType, optional: false)
        let sourceType = attribute("sourceType", type: .stringAttributeType, optional: false, defaultValue: FoodSourceType.off.rawValue)
        let barcode = attribute("barcode", type: .stringAttributeType, optional: true)
        let name = attribute("name", type: .stringAttributeType, optional: false, defaultValue: "")
        let brand = attribute("brand", type: .stringAttributeType, optional: true)
        let imageURL = attribute("imageURL", type: .stringAttributeType, optional: true)
        let imageLocalPath = attribute("imageLocalPath", type: .stringAttributeType, optional: true)
        let nutrimentsJSON = attribute("nutrimentsJSON", type: .binaryDataAttributeType, optional: false, defaultValue: Data())
        let nutrimentsEstimatedJSON = attribute("nutrimentsEstimatedJSON", type: .binaryDataAttributeType, optional: true)
        let unitMetaJSON = attribute("unitMetaJSON", type: .binaryDataAttributeType, optional: true)
        let isInFridge = attribute("isInFridge", type: .booleanAttributeType, optional: false, defaultValue: true)
        let usageCount = attribute("usageCount", type: .integer32AttributeType, optional: false, defaultValue: 0)
        let createdAt = attribute("createdAt", type: .dateAttributeType, optional: false, defaultValue: Date())
        let updatedAt = attribute("updatedAt", type: .dateAttributeType, optional: false, defaultValue: Date())

        // Meal attributes
        let mealId = attribute("id", type: .UUIDAttributeType, optional: false)
        let date = attribute("date", type: .dateAttributeType, optional: false, defaultValue: Date())
        let title = attribute("title", type: .stringAttributeType, optional: true)
        let mealCategoryName = attribute("categoryName", type: .stringAttributeType, optional: true)
        let photoLocalPath = attribute("photoLocalPath", type: .stringAttributeType, optional: true)
        let totalsJSON = attribute("totalsJSON", type: .binaryDataAttributeType, optional: true)
        let isIncomplete = attribute("isIncomplete", type: .booleanAttributeType, optional: false, defaultValue: false)

        // MealItem attributes
        let mealItemId = attribute("id", type: .UUIDAttributeType, optional: false)
        let label = attribute("label", type: .stringAttributeType, optional: false, defaultValue: "")
        let quantityGrams = attribute("quantityGrams", type: .doubleAttributeType, optional: true)
        let quantitySource = attribute("quantitySource", type: .stringAttributeType, optional: false, defaultValue: QuantitySource.unknown.rawValue)
        let matchStatus = attribute("matchStatus", type: .stringAttributeType, optional: false, defaultValue: MatchStatus.pending.rawValue)
        let confidence = attribute("confidence", type: .doubleAttributeType, optional: true)
        let fallbackName = attribute("fallbackName", type: .stringAttributeType, optional: true)
        let fallbackNutrientsJSON = attribute("fallbackNutrientsJSON", type: .binaryDataAttributeType, optional: true)
        let energyKcalPerG = attribute("energyKcalPerG", type: .doubleAttributeType, optional: true)
        let proteinPerG = attribute("proteinPerG", type: .doubleAttributeType, optional: true)
        let carbsPerG = attribute("carbsPerG", type: .doubleAttributeType, optional: true)
        let fatPerG = attribute("fatPerG", type: .doubleAttributeType, optional: true)

        // Category attributes
        let categoryId = attribute("id", type: .UUIDAttributeType, optional: false)
        let categoryName = attribute("name", type: .stringAttributeType, optional: false, defaultValue: "")
        let sortOrder = attribute("sortOrder", type: .integer32AttributeType, optional: false, defaultValue: 0)
        let colorHex = attribute("colorHex", type: .stringAttributeType, optional: true)

        // Relationships
        let foodCategories = relationship("categories", destination: category, toMany: true, deleteRule: .nullifyDeleteRule)
        let categoryFoodItems = relationship("foodItems", destination: foodItem, toMany: true, deleteRule: .nullifyDeleteRule)
        foodCategories.inverseRelationship = categoryFoodItems
        categoryFoodItems.inverseRelationship = foodCategories

        let mealCategories = relationship("categories", destination: category, toMany: true, deleteRule: .nullifyDeleteRule)
        let categoryMeals = relationship("meals", destination: meal, toMany: true, deleteRule: .nullifyDeleteRule)
        mealCategories.inverseRelationship = categoryMeals
        categoryMeals.inverseRelationship = mealCategories

        let mealItems = relationship("items", destination: mealItem, toMany: true, deleteRule: .cascadeDeleteRule)
        let itemMeal = relationship("meal", destination: meal, toMany: false, deleteRule: .nullifyDeleteRule)
        itemMeal.isOptional = false
        mealItems.inverseRelationship = itemMeal
        itemMeal.inverseRelationship = mealItems

        let linkedFoodItem = relationship("linkedFoodItem", destination: foodItem, toMany: false, deleteRule: .nullifyDeleteRule)
        let linkedMealItems = relationship("linkedMealItems", destination: mealItem, toMany: true, deleteRule: .nullifyDeleteRule)
        linkedFoodItem.inverseRelationship = linkedMealItems
        linkedMealItems.inverseRelationship = linkedFoodItem

        let suggestedFoodItem = relationship("suggestedFoodItem", destination: foodItem, toMany: false, deleteRule: .nullifyDeleteRule)
        let suggestedMealItems = relationship("suggestedMealItems", destination: mealItem, toMany: true, deleteRule: .nullifyDeleteRule)
        suggestedFoodItem.inverseRelationship = suggestedMealItems
        suggestedMealItems.inverseRelationship = suggestedFoodItem

        foodItem.properties = [
            foodId, sourceType, barcode, name, brand, imageURL, imageLocalPath,
            nutrimentsJSON, nutrimentsEstimatedJSON, unitMetaJSON, isInFridge,
            usageCount, createdAt, updatedAt,
            foodCategories, linkedMealItems, suggestedMealItems
        ]

        meal.properties = [
            mealId, date, title, mealCategoryName, photoLocalPath, totalsJSON, isIncomplete,
            mealItems, mealCategories
        ]

        mealItem.properties = [
            mealItemId, label, quantityGrams, quantitySource, matchStatus,
            confidence, fallbackName, fallbackNutrientsJSON,
            energyKcalPerG, proteinPerG, carbsPerG, fatPerG,
            itemMeal, linkedFoodItem, suggestedFoodItem
        ]

        category.properties = [
            categoryId, categoryName, sortOrder, colorHex,
            categoryFoodItems, categoryMeals
        ]

        model.entities = [foodItem, meal, mealItem, category]
        return model
    }

    private static func attribute(_ name: String, type: NSAttributeType, optional: Bool, defaultValue: Any? = nil) -> NSAttributeDescription {
        let attribute = NSAttributeDescription()
        attribute.name = name
        attribute.attributeType = type
        attribute.isOptional = optional
        if let defaultValue {
            attribute.defaultValue = defaultValue
        }
        return attribute
    }

    private static func relationship(
        _ name: String,
        destination: NSEntityDescription,
        toMany: Bool,
        deleteRule: NSDeleteRule
    ) -> NSRelationshipDescription {
        let relationship = NSRelationshipDescription()
        relationship.name = name
        relationship.destinationEntity = destination
        relationship.deleteRule = deleteRule
        relationship.minCount = 0
        relationship.maxCount = toMany ? 0 : 1
        relationship.isOptional = true
        return relationship
    }
}

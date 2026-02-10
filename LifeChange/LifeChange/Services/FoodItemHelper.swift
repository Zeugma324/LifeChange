import Foundation
import CoreData

enum FoodItemHelper {
    static func upsert(from product: OFFProduct, context: NSManagedObjectContext, setInFridge: Bool? = nil) -> FoodItem {
        let request: NSFetchRequest<FoodItem> = FoodItem.fetchRequest()
        request.predicate = NSPredicate(format: "barcode == %@", product.barcode)
        request.fetchLimit = 1

        let item: FoodItem
        if let existing = try? context.fetch(request).first {
            item = existing
        } else {
            item = FoodItem(context: context)
            item.id = UUID()
            item.createdAt = Date()
            item.usageCount = 0
            item.isInFridge = setInFridge ?? false
        }

        item.sourceType = FoodSourceType.off.rawValue
        item.barcode = product.barcode
        item.name = product.name
        item.brand = product.brands
        item.imageURL = product.imageURL
        item.nutrimentsJSON = JSONUtils.data(from: product.nutriments) ?? Data()
        item.nutrimentsEstimatedJSON = JSONUtils.data(from: product.nutrimentsEstimated ?? [:])

        var unitMeta: [String: Any] = [:]
        if let nutritionDataPer = product.nutritionDataPer { unitMeta["nutrition_data_per"] = nutritionDataPer }
        if let servingSize = product.servingSize { unitMeta["serving_size"] = servingSize }
        if let quantity = product.quantity { unitMeta["quantity"] = quantity }
        item.unitMetaJSON = JSONUtils.data(from: unitMeta)

        if let setInFridge {
            item.isInFridge = setInFridge
        }

        item.updatedAt = Date()
        return item
    }
}

import Foundation
import CoreData

@MainActor
final class ScanViewModel: ObservableObject {
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var scannedCode: String?
    @Published var offProduct: OFFProduct?
    @Published var existingFoodItem: FoodItem?

    func handleScan(code: String, env: AppEnvironment, context: NSManagedObjectContext) {
        guard scannedCode != code else { return }
        scannedCode = code
        errorMessage = nil
        offProduct = nil
        existingFoodItem = nil

        let request: NSFetchRequest<FoodItem> = FoodItem.fetchRequest()
        request.predicate = NSPredicate(format: "barcode == %@", code)
        request.fetchLimit = 1

        if let local = try? context.fetch(request).first {
            existingFoodItem = local
            return
        }

        isLoading = true
        Task {
            do {
                let product = try await env.openFoodFacts.fetchProduct(
                    barcode: code,
                    includeEstimated: true,
                    allowV0Fallback: env.settings.enableV0Fallback
                )
                self.offProduct = product
                if product == nil {
                    self.errorMessage = "Produit introuvable sur Open Food Facts."
                }
            } catch {
                self.errorMessage = "Erreur lors de la récupération du produit."
            }
            self.isLoading = false
        }
    }

    func addToFridge(product: OFFProduct, context: NSManagedObjectContext) {
        let item = FoodItem(context: context)
        item.id = UUID()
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
        item.isInFridge = true
        item.usageCount = 0
        item.createdAt = Date()
        item.updatedAt = Date()

        do {
            try context.save()
            existingFoodItem = item
            offProduct = nil
        } catch {
            errorMessage = "Impossible d'enregistrer le produit."
        }
    }
}

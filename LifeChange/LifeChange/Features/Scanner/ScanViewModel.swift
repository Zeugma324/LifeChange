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
        let item = FoodItemHelper.upsert(from: product, context: context, setInFridge: true)

        do {
            try context.save()
            existingFoodItem = item
            offProduct = nil
        } catch {
            errorMessage = "Impossible d'enregistrer le produit."
        }
    }
}

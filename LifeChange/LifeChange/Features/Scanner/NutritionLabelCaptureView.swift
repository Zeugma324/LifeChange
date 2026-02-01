import SwiftUI
import CoreData

struct NutritionLabelCaptureView: View {
    @EnvironmentObject private var env: AppEnvironment
    @Environment(\.managedObjectContext) private var context

    @State private var showingCamera = false
    @State private var isAnalyzing = false
    @State private var errorMessage: String?
    @State private var form = NutritionFormState()

    var body: some View {
        Form {
            Section {
                Button("Photo table nutritionnelle") {
                    showingCamera = true
                }
                if isAnalyzing {
                    ProgressView("Analyse...")
                }
                if let errorMessage {
                    Text(errorMessage)
                        .foregroundColor(.red)
                }
            }

            Section(header: Text("Produit")) {
                TextField("Nom", text: $form.productName)
            }

            Section(header: Text("Nutriments / 100g")) {
                nutrientField("Énergie kJ", text: $form.energyKj)
                nutrientField("Énergie kcal", text: $form.energyKcal)
                nutrientField("Lipides (g)", text: $form.fatG)
                nutrientField("Glucides (g)", text: $form.carbsG)
                nutrientField("Protéines (g)", text: $form.proteinG)
                nutrientField("Fibres (g)", text: $form.fiberG)
                nutrientField("Sucres (g)", text: $form.sugarsG)
                nutrientField("Sel (g)", text: $form.saltG)
                nutrientField("Sodium (g)", text: $form.sodiumG)
            }

            Section {
                Button("Créer et ajouter au Frigo") {
                    createFoodItem()
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .navigationTitle("Créer un produit")
        .sheet(isPresented: $showingCamera) {
            PhotoCaptureView(onImage: { image in
                analyze(image: image)
            }, onCancel: {})
        }
    }

    private func nutrientField(_ label: String, text: Binding<String>) -> some View {
        TextField(label, text: text)
            .keyboardType(.decimalPad)
    }

    private func analyze(image: UIImage) {
        guard let data = image.jpegData(compressionQuality: 0.8) else {
            errorMessage = "Photo invalide."
            return
        }

        isAnalyzing = true
        errorMessage = nil

        Task {
            do {
                let extraction = try await env.llmClient.extractNutritionLabel(imageData: data)
                form = NutritionFormState(from: extraction)
            } catch {
                errorMessage = "Analyse LLM indisponible (à configurer)."
            }
            isAnalyzing = false
        }
    }

    private func createFoodItem() {
        let item = FoodItem(context: context)
        item.id = UUID()
        item.sourceType = FoodSourceType.custom.rawValue
        item.name = form.productName.isEmpty ? "Produit personnalisé" : form.productName
        item.isInFridge = true
        item.usageCount = 0
        item.createdAt = Date()
        item.updatedAt = Date()

        var nutriments: [String: Any] = [:]
        if let value = Double(form.energyKj.replacingOccurrences(of: ",", with: ".")) { nutriments["energy-kj_100g"] = value }
        if let value = Double(form.energyKcal.replacingOccurrences(of: ",", with: ".")) { nutriments["energy-kcal_100g"] = value }
        if let value = Double(form.fatG.replacingOccurrences(of: ",", with: ".")) { nutriments["fat_100g"] = value }
        if let value = Double(form.carbsG.replacingOccurrences(of: ",", with: ".")) { nutriments["carbohydrates_100g"] = value }
        if let value = Double(form.proteinG.replacingOccurrences(of: ",", with: ".")) { nutriments["proteins_100g"] = value }
        if let value = Double(form.fiberG.replacingOccurrences(of: ",", with: ".")) { nutriments["fiber_100g"] = value }
        if let value = Double(form.sugarsG.replacingOccurrences(of: ",", with: ".")) { nutriments["sugars_100g"] = value }
        if let value = Double(form.saltG.replacingOccurrences(of: ",", with: ".")) { nutriments["salt_100g"] = value }
        if let value = Double(form.sodiumG.replacingOccurrences(of: ",", with: ".")) { nutriments["sodium_100g"] = value }

        item.nutrimentsJSON = JSONUtils.data(from: nutriments) ?? Data()
        item.nutrimentsEstimatedJSON = nil

        do {
            try context.save()
        } catch {
            errorMessage = "Impossible d'enregistrer le produit."
        }
    }
}

struct NutritionFormState {
    var productName: String = ""
    var energyKj: String = ""
    var energyKcal: String = ""
    var fatG: String = ""
    var carbsG: String = ""
    var proteinG: String = ""
    var fiberG: String = ""
    var sugarsG: String = ""
    var saltG: String = ""
    var sodiumG: String = ""

    init() {}

    init(from extraction: LLMNutritionExtraction) {
        productName = extraction.productName ?? ""
        energyKj = extraction.nutrientsPer100g.energyKj.map { String($0) } ?? ""
        energyKcal = extraction.nutrientsPer100g.energyKcal.map { String($0) } ?? ""
        fatG = extraction.nutrientsPer100g.fatG.map { String($0) } ?? ""
        carbsG = extraction.nutrientsPer100g.carbsG.map { String($0) } ?? ""
        proteinG = extraction.nutrientsPer100g.proteinG.map { String($0) } ?? ""
        fiberG = extraction.nutrientsPer100g.fiberG.map { String($0) } ?? ""
        sugarsG = extraction.nutrientsPer100g.sugarsG.map { String($0) } ?? ""
        saltG = extraction.nutrientsPer100g.saltG.map { String($0) } ?? ""
        sodiumG = extraction.nutrientsPer100g.sodiumG.map { String($0) } ?? ""
    }
}

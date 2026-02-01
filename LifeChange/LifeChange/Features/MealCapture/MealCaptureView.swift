import SwiftUI
import CoreData

struct MealCaptureView: View {
    @EnvironmentObject private var env: AppEnvironment
    @Environment(\.managedObjectContext) private var context

    @StateObject private var viewModel = MealCaptureViewModel()
    @State private var showingCamera = false
    @State private var showingFridgePicker = false
    @State private var selectedItemIndex: Int?
    @State private var newItemName = ""
    @State private var showSaveAlert = false

    var body: some View {
        NavigationView {
            VStack(spacing: 16) {
                if let image = viewModel.photo {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFit()
                        .frame(height: 200)
                        .cornerRadius(12)
                }

                HStack {
                    Button("Prendre une photo") {
                        showingCamera = true
                    }
                    .buttonStyle(.borderedProminent)

                    if viewModel.isAnalyzing {
                        ProgressView()
                    }
                }

                if let error = viewModel.analysisError {
                    Text(error)
                        .foregroundColor(.red)
                }

                if !viewModel.draftItems.isEmpty {
                    ScrollView {
                        VStack(spacing: 12) {
                            ForEach(Array(viewModel.draftItems.enumerated()), id: \.element.id) { index, _ in
                                MealItemRowView(
                                    item: $viewModel.draftItems[index],
                                    onPickFromFridge: {
                                        selectedItemIndex = index
                                        showingFridgePicker = true
                                    }
                                )
                            }
                        }
                    }
                }

                HStack {
                    TextField("Ajouter un aliment (manuel)", text: $newItemName)
                        .textFieldStyle(.roundedBorder)
                    Button("Ajouter") {
                        viewModel.addManualItem(named: newItemName)
                        newItemName = ""
                    }
                    .disabled(newItemName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }

                Button("Enregistrer le repas") {
                    if viewModel.canSave {
                        viewModel.saveMeal(env: env, context: context)
                    } else {
                        showSaveAlert = true
                    }
                }
                .buttonStyle(.bordered)
                .disabled(viewModel.draftItems.isEmpty)

                Spacer()
            }
            .padding()
            .navigationTitle("Nouveau plat")
            .sheet(isPresented: $showingCamera) {
                PhotoCaptureView(
                    onImage: { image in
                        viewModel.analyze(image: image, env: env, context: context)
                    },
                    onCancel: {}
                )
            }
            .sheet(isPresented: $showingFridgePicker) {
                if let index = selectedItemIndex {
                    FridgePickerView { item in
                        viewModel.linkFoodItem(item, at: index)
                        showingFridgePicker = false
                    }
                }
            }
            .alert("Validation requise", isPresented: $showSaveAlert) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("Merci de confirmer le match pour chaque aliment avant d'enregistrer.")
            }
        }
    }
}

@MainActor
final class MealCaptureViewModel: ObservableObject {
    @Published var isAnalyzing = false
    @Published var analysisError: String?
    @Published var photo: UIImage?
    @Published var draftItems: [MealItemDraft] = []

    var canSave: Bool {
        !draftItems.isEmpty && draftItems.allSatisfy { $0.matchStatus == .confirmed }
    }

    func analyze(image: UIImage, env: AppEnvironment, context: NSManagedObjectContext) {
        photo = image
        analysisError = nil
        isAnalyzing = true
        draftItems = []

        guard let data = image.jpegData(compressionQuality: 0.8) else {
            analysisError = "Photo invalide."
            isAnalyzing = false
            return
        }

        Task {
            do {
                let analysis = try await env.llmClient.analyzeMealPhoto(imageData: data)
                let fridgeItems = fetchFridgeItems(context: context)
                draftItems = analysis.items.map { item in
                    var suggested: FoodItem?
                    var matchType: FridgeMatchType = .none
                    var reason: String? = nil

                    if let suggestion = item.fridgeMatchSuggestion,
                       let suggestedId = suggestion.suggestedFoodItemId,
                       let match = fridgeItems.first(where: { $0.id == suggestedId }) {
                        suggested = match
                        matchType = suggestion.matchType
                        reason = suggestion.reason
                    } else if let localSuggestion = env.foodMatcher.suggestMatch(for: item.name, in: fridgeItems) {
                        suggested = localSuggestion.foodItem
                        matchType = localSuggestion.matchType
                        reason = localSuggestion.reason
                    }

                    return MealItemDraft(
                        name: item.name,
                        confidence: item.confidence,
                        quantityGrams: item.quantityG,
                        quantitySource: item.quantityG == nil ? .unknown : .llmEstimate,
                        suggestedFoodItem: suggested,
                        linkedFoodItem: nil,
                        matchStatus: .pending,
                        matchReason: reason,
                        matchType: matchType
                    )
                }
            } catch {
                analysisError = "Analyse LLM indisponible (à configurer)."
            }
            isAnalyzing = false
        }
    }

    func addManualItem(named name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        draftItems.append(
            MealItemDraft(
                name: trimmed,
                confidence: 0,
                quantityGrams: nil,
                quantitySource: .unknown,
                suggestedFoodItem: nil,
                linkedFoodItem: nil,
                matchStatus: .pending,
                matchReason: nil,
                matchType: .none
            )
        )
    }

    func linkFoodItem(_ item: FoodItem, at index: Int) {
        guard draftItems.indices.contains(index) else { return }
        draftItems[index].linkedFoodItem = item
        draftItems[index].matchStatus = .confirmed
    }

    func saveMeal(env: AppEnvironment, context: NSManagedObjectContext) {
        let meal = Meal(context: context)
        meal.id = UUID()
        meal.date = Date()

        if let image = photo {
            meal.photoLocalPath = env.fileStore.saveJPEG(image, prefix: "meal")
        }

        var nutrientItems: [(StandardNutrients, Double?)] = []

        for draft in draftItems {
            let item = MealItem(context: context)
            item.id = UUID()
            item.label = draft.name
            item.quantityGrams = draft.quantityGrams
            item.quantitySource = draft.quantitySource.rawValue
            item.matchStatus = draft.matchStatus.rawValue
            item.confidence = draft.confidence
            item.meal = meal

            if let linked = draft.linkedFoodItem {
                item.linkedFoodItem = linked
                linked.usageCount += 1
                linked.updatedAt = Date()

                let nutrients = env.nutritionEngine.standardNutrients(
                    raw: linked.nutriments,
                    estimated: linked.nutrimentsEstimated,
                    useEstimated: env.settings.useEstimatedNutrients
                )
                nutrientItems.append((nutrients, draft.quantityGrams))
            } else {
                item.fallbackName = draft.name
            }
        }

        let totals = env.nutritionEngine.totals(for: nutrientItems)
        meal.isIncomplete = totals.isIncomplete
        meal.totalsJSON = try? JSONEncoder().encode(totals)

        do {
            try context.save()
            draftItems = []
            photo = nil
        } catch {
            analysisError = "Impossible d'enregistrer le repas."
        }
    }

    private func fetchFridgeItems(context: NSManagedObjectContext) -> [FoodItem] {
        let request: NSFetchRequest<FoodItem> = FoodItem.fetchRequest()
        request.predicate = NSPredicate(format: "isInFridge == YES")
        return (try? context.fetch(request)) ?? []
    }
}

struct MealItemDraft: Identifiable {
    let id = UUID()
    var name: String
    var confidence: Double
    var quantityGrams: Double?
    var quantitySource: QuantitySource
    var suggestedFoodItem: FoodItem?
    var linkedFoodItem: FoodItem?
    var matchStatus: MatchStatus
    var matchReason: String?
    var matchType: FridgeMatchType
}

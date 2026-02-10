import SwiftUI
import CoreData

struct MealCaptureView: View {
    @EnvironmentObject private var env: AppEnvironment
    @Environment(\.managedObjectContext) private var context

    @StateObject private var viewModel = MealCaptureViewModel()
    @State private var captureRequested = false
    @State private var showingFridgePicker = false
    @State private var showingLookup = false
    @State private var selectedItemId: UUID?
    @State private var showingAddMenu = false
    @State private var lookupInitialMode: FoodLookupView.Mode = .scan

    var body: some View {
        ZStack {
                if viewModel.photo == nil {
                    CameraCaptureView(
                        captureRequested: $captureRequested,
                        isActive: env.selectedTab == .meal,
                        onImage: { image in
                            viewModel.analyze(image: image, env: env, context: context)
                        },
                        onError: { message in
                            viewModel.analysisError = message
                        }
                    )
                    .ignoresSafeArea()

                    VStack(spacing: 12) {
                        if let error = viewModel.analysisError {
                            Text(error)
                                .foregroundColor(.white)
                                .padding(10)
                                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                                .overlay(GlassStroke(cornerRadius: 12))
                        }

                        Spacer()

                        Button {
                            captureRequested = true
                        } label: {
                            ZStack {
                                Circle()
                                    .fill(Color.white.opacity(0.9))
                                    .frame(width: 70, height: 70)
                                Circle()
                                    .stroke(Color.white.opacity(0.7), lineWidth: 4)
                                    .frame(width: 86, height: 86)
                            }
                        }
                        .padding(.bottom, AppConstants.tabBarInset - 10)
                    }
                    .padding(.horizontal, 20)
                } else {
                    ScrollView {
                        VStack(spacing: 16) {
                            if showControls {
                                TextField("Titre du plat", text: $viewModel.dishTitle)
                                    .textFieldStyle(.roundedBorder)
                                    .submitLabel(.done)
                                    .onSubmit {
                                        viewModel.reanalyze(env: env, context: context)
                                    }
                            }

                            if let image = viewModel.photo {
                                Image(uiImage: image)
                                    .resizable()
                                    .scaledToFit()
                                    .frame(height: viewModel.isAnalyzing ? 240 : 200)
                                    .cornerRadius(12)
                                    .frame(maxWidth: .infinity, alignment: viewModel.isAnalyzing ? .center : .leading)
                                    .transition(.opacity.combined(with: .scale))
                                    .animation(.spring(response: 0.45, dampingFraction: 0.8), value: viewModel.isAnalyzing)
                            }

                            if let error = viewModel.analysisError {
                                Text(error)
                                    .foregroundColor(.red)
                            }

                            if !viewModel.draftItems.isEmpty {
                                LazyVStack(spacing: 12) {
                                    ForEach($viewModel.draftItems) { $item in
                                        let id = item.id
                                        MealItemRowView(
                                            item: $item,
                                            onPickFromFridge: {
                                                selectedItemId = id
                                                showingFridgePicker = true
                                            },
                                            onLookup: {
                                                selectedItemId = id
                                                showingLookup = true
                                            },
                                            onDelete: {
                                                viewModel.removeDraftItem(id: id)
                                            }
                                        )
                                    }
                                }
                            }

                            if showControls {
                                HStack(spacing: 12) {
                                    Button {
                                        viewModel.resetForNewPhoto()
                                    } label: {
                                        Label("Reprendre une photo", systemImage: "camera.rotate")
                                    }
                                    .buttonStyle(.borderedProminent)
                                    .tint(Color.blue.opacity(0.8))

                                    Button {
                                        viewModel.reanalyze(env: env, context: context)
                                    } label: {
                                        Label("Recalculer", systemImage: "arrow.clockwise")
                                    }
                                    .buttonStyle(.bordered)
                                }

                                Button {
                                    showingAddMenu = true
                                } label: {
                                    Label("Ajouter un aliment", systemImage: "plus")
                                }
                                .buttonStyle(.bordered)

                                if let estimated = viewModel.estimatedTotals {
                                    Text("Estimation: \(Int(estimated.energyKcal)) kcal")
                                        .font(.subheadline)
                                        .foregroundColor(.secondary)
                                }

                                HStack(spacing: 12) {
                                    Button {
                                        viewModel.estimateTotals(env: env)
                                    } label: {
                                        Label("Estimer (IA)", systemImage: "sparkles")
                                    }
                                    .buttonStyle(.borderedProminent)
                                    .tint(Color.purple.opacity(0.8))
                                    .disabled(viewModel.draftItems.isEmpty || viewModel.isEstimating)

                                    Button {
                                        viewModel.saveMeal(env: env, context: context)
                                    } label: {
                                        Label("Enregistrer", systemImage: "checkmark.circle")
                                    }
                                    .buttonStyle(.bordered)
                                    .disabled(viewModel.draftItems.isEmpty)
                                }
                            }

                            // Keep natural under-tab scrolling while reserving room so bottom actions stay tappable.
                            Color.clear
                                .frame(height: AppConstants.mealScrollBottomBuffer)
                                .allowsHitTesting(false)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .animation(.easeInOut(duration: 0.25), value: viewModel.photo)
                        .animation(.spring(response: 0.35, dampingFraction: 0.8), value: viewModel.draftItems.count)
                    }
                    .padding()
                }

                if viewModel.isAnalyzing {
                    ZStack {
                        Color.black.opacity(0.12)
                            .ignoresSafeArea()
                        VStack(spacing: 12) {
                            ProgressView()
                            Text("Analyse en cours…")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                        }
                        .padding()
                        .liquidGlassCard(cornerRadius: 16)
                    }
                }

                if viewModel.isEstimating {
                    ZStack {
                        Color.black.opacity(0.12)
                            .ignoresSafeArea()
                        VStack(spacing: 12) {
                            ProgressView()
                            Text("Calcul en cours…")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                        }
                        .padding()
                        .liquidGlassCard(cornerRadius: 16)
                    }
                }
            }
        .scrollDismissesKeyboard(.interactively)
        .toolbar(.hidden, for: .navigationBar)
        .onChange(of: viewModel.dishTitle) {
            viewModel.estimatedTotals = nil
            viewModel.estimateReview = nil
        }
            .sheet(isPresented: $showingFridgePicker) {
                if let id = selectedItemId {
                    FridgePickerView { item in
                        viewModel.linkFoodItem(item, id: id)
                        showingFridgePicker = false
                    }
                }
            }
            .sheet(isPresented: $showingLookup) {
                FoodLookupView(initialMode: lookupInitialMode) { product in
                    if let id = selectedItemId {
                        viewModel.linkProduct(product, id: id, env: env, context: context)
                    } else {
                        viewModel.addProductAsDraft(product, env: env, context: context)
                    }
                    selectedItemId = nil
                    showingLookup = false
                }
                .environmentObject(env)
            }
            .confirmationDialog("Ajouter un aliment", isPresented: $showingAddMenu) {
                Button("Scanner un code-barres") {
                    lookupInitialMode = .scan
                    selectedItemId = nil
                    showingLookup = true
                }
                Button("Recherche OpenFoodFacts") {
                    lookupInitialMode = .search
                    selectedItemId = nil
                    showingLookup = true
                }
                Button("Annuler", role: .cancel) {}
            }
            .sheet(item: $viewModel.estimateReview) { review in
                MealEstimateReviewSheet(
                    review: review,
                    photo: viewModel.photo,
                    dishTitle: viewModel.displayDishTitle,
                    onCancel: {
                        viewModel.estimateReview = nil
                    },
                    onAdd: { category in
                        viewModel.saveEstimatedMeal(categoryName: category, env: env, context: context)
                    }
                )
            }
    }

    private var showControls: Bool {
        viewModel.photo != nil && !viewModel.isAnalyzing
    }
}

@MainActor
final class MealCaptureViewModel: ObservableObject {
    @Published var isAnalyzing = false
    @Published var isEstimating = false
    @Published var analysisError: String?
    @Published var photo: UIImage?
    @Published var draftItems: [MealItemDraft] = []
    @Published var dishTitle: String = ""
    @Published var estimatedTotals: MealTotals?
    @Published var estimateReview: MealEstimateReview?

    var canSave: Bool {
        !draftItems.isEmpty
    }

    var displayDishTitle: String {
        let trimmed = dishTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty { return trimmed }
        return estimateReview?.breakdown.dishTitle ?? "Plat"
    }

    func analyze(image: UIImage, env: AppEnvironment, context: NSManagedObjectContext) {
        photo = image
        analysisError = nil
        isAnalyzing = true
        draftItems = []
        estimatedTotals = nil
        estimateReview = nil

        guard let data = image.jpegData(compressionQuality: 0.8) else {
            analysisError = "Photo invalide."
            isAnalyzing = false
            return
        }

        Task {
            do {
                let titleForPrompt = dishTitle.trimmingCharacters(in: .whitespacesAndNewlines)
                let analysis = try await env.llmClient.analyzeMealPhoto(
                    imageData: data,
                    dishTitle: titleForPrompt.isEmpty ? nil : titleForPrompt
                )
                if titleForPrompt.isEmpty, let suggestedTitle = analysis.dishTitle, !suggestedTitle.isEmpty {
                    dishTitle = suggestedTitle
                }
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

                    let quantity = item.quantityG ?? estimateQuantity(for: item.name)
                    return MealItemDraft(
                        name: item.name,
                        confidence: item.confidence,
                        quantityGrams: quantity,
                        quantitySource: quantity == nil ? .unknown : .llmEstimate,
                        suggestedFoodItem: suggested,
                        linkedFoodItem: nil,
                        matchStatus: .pending,
                        matchReason: reason,
                        matchType: matchType
                    )
                }
            } catch {
                analysisError = llmErrorMessage(for: error, fallback: "Analyse LLM indisponible (à configurer).")
            }
            isAnalyzing = false
        }
    }

    func reanalyze(env: AppEnvironment, context: NSManagedObjectContext) {
        guard let image = photo else { return }
        analyze(image: image, env: env, context: context)
    }

    func resetForNewPhoto() {
        photo = nil
        analysisError = nil
        draftItems = []
        estimatedTotals = nil
        estimateReview = nil
    }

    func addManualItem(named name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        estimatedTotals = nil
        estimateReview = nil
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

    func linkFoodItem(_ item: FoodItem, id: UUID) {
        guard let index = draftItems.firstIndex(where: { $0.id == id }) else { return }
        estimatedTotals = nil
        estimateReview = nil
        draftItems[index].linkedFoodItem = item
        draftItems[index].matchStatus = .confirmed
    }

    func linkProduct(_ product: OFFProduct, id: UUID, env: AppEnvironment, context: NSManagedObjectContext) {
        guard let index = draftItems.firstIndex(where: { $0.id == id }) else { return }
        estimatedTotals = nil
        estimateReview = nil
        let foodItem = FoodItemHelper.upsert(from: product, context: context)
        draftItems[index].linkedFoodItem = foodItem
        draftItems[index].matchStatus = .confirmed
        draftItems[index].matchReason = "Produit scanné/recherché"
        draftItems[index].matchType = .none
    }

    func addProductAsDraft(_ product: OFFProduct, env: AppEnvironment, context: NSManagedObjectContext) {
        estimatedTotals = nil
        estimateReview = nil
        let foodItem = FoodItemHelper.upsert(from: product, context: context)
        draftItems.append(
            MealItemDraft(
                name: foodItem.name,
                confidence: 0,
                quantityGrams: 100,
                quantitySource: .user,
                suggestedFoodItem: nil,
                linkedFoodItem: foodItem,
                matchStatus: .confirmed,
                matchReason: "Ajout via scan/recherche",
                matchType: .none
            )
        )
    }

    func removeDraftItem(id: UUID) {
        guard let index = draftItems.firstIndex(where: { $0.id == id }) else { return }
        estimatedTotals = nil
        estimateReview = nil
        draftItems.remove(at: index)
    }

    func estimateTotals(env: AppEnvironment) {
        guard !draftItems.isEmpty, !isEstimating else { return }
        isEstimating = true
        analysisError = nil

        let items = draftItems.map { draft in
            LLMMealItem(
                name: draft.name,
                confidence: draft.confidence,
                quantityG: draft.quantityGrams,
                quantityConfidence: draft.quantityGrams == nil ? 0 : 0.6,
                fridgeMatchSuggestion: nil,
                notes: nil
            )
        }

        Task {
            do {
                let estimate = try await env.llmClient.estimateMealBreakdown(
                    dishTitle: dishTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : dishTitle,
                    items: items
                )
                if dishTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                   let suggested = estimate.dishTitle,
                   !suggested.isEmpty {
                    dishTitle = suggested
                }
                estimatedTotals = estimate.totals
                estimateReview = MealEstimateReview(breakdown: estimate)
            } catch {
                analysisError = llmErrorMessage(for: error, fallback: "Estimation LLM indisponible.")
            }
            isEstimating = false
        }
    }

    func saveEstimatedMeal(categoryName: String, env: AppEnvironment, context: NSManagedObjectContext) {
        guard let review = estimateReview else { return }

        let meal = Meal(context: context)
        meal.id = UUID()
        meal.date = Date()
        meal.categoryName = categoryName
        let trimmedTitle = dishTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmedTitle.isEmpty {
            meal.title = trimmedTitle
        } else if let suggested = review.breakdown.dishTitle, !suggested.isEmpty {
            meal.title = suggested
        }

        if let image = photo {
            meal.photoLocalPath = env.fileStore.saveJPEG(image, prefix: "meal")
        }

        for item in review.breakdown.items {
            let mealItem = MealItem(context: context)
            mealItem.id = UUID()
            mealItem.label = item.name
            mealItem.quantityGramsValue = item.quantityG
            mealItem.quantitySource = QuantitySource.llmEstimate.rawValue
            mealItem.matchStatus = MatchStatus.pending.rawValue
            mealItem.confidenceValue = nil
            mealItem.meal = meal
            mealItem.fallbackName = item.name

            var nutrients = StandardNutrients(
                energyKcal: item.energyKcal,
                proteinG: item.proteinG,
                carbsG: item.carbsG,
                fatG: item.fatG,
                fiberG: item.fiberG,
                sugarsG: item.sugarsG,
                saltG: item.saltG
            )
            if let grams = item.quantityG, grams > 0 {
                let factor = 100.0 / grams
                nutrients = StandardNutrients(
                    energyKcal: nutrients.energyKcal.map { $0 * factor },
                    proteinG: nutrients.proteinG.map { $0 * factor },
                    carbsG: nutrients.carbsG.map { $0 * factor },
                    fatG: nutrients.fatG.map { $0 * factor },
                    fiberG: nutrients.fiberG.map { $0 * factor },
                    sugarsG: nutrients.sugarsG.map { $0 * factor },
                    saltG: nutrients.saltG.map { $0 * factor }
                )
            }
            mealItem.fallbackNutrientsJSON = try? JSONEncoder().encode(nutrients)
            mealItem.nutrientRate = NutrientRate(fromPer100g: nutrients)
        }

        meal.isIncomplete = review.breakdown.totals.isIncomplete
        meal.totalsJSON = try? JSONEncoder().encode(review.breakdown.totals)

        do {
            try context.save()
            draftItems = []
            photo = nil
            dishTitle = ""
            estimatedTotals = nil
            estimateReview = nil
            withAnimation(.easeInOut) {
                env.selectedTab = .today
            }
        } catch {
            analysisError = "Impossible d'enregistrer le repas."
        }
    }

    func saveMeal(env: AppEnvironment, context: NSManagedObjectContext) {
        let meal = Meal(context: context)
        meal.id = UUID()
        meal.date = Date()
        let trimmedTitle = dishTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        meal.title = trimmedTitle.isEmpty ? nil : trimmedTitle

        if let image = photo {
            meal.photoLocalPath = env.fileStore.saveJPEG(image, prefix: "meal")
        }

        var nutrientItems: [(StandardNutrients, Double?)] = []

        for draft in draftItems {
            let item = MealItem(context: context)
            item.id = UUID()
            item.label = draft.name
            item.quantityGramsValue = draft.quantityGrams
            item.quantitySource = draft.quantitySource.rawValue
            item.matchStatus = draft.matchStatus.rawValue
            item.confidenceValue = draft.confidence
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
                item.nutrientRate = NutrientRate(fromPer100g: nutrients)
                nutrientItems.append((nutrients, draft.quantityGrams))
            } else {
                item.fallbackName = draft.name
            }
        }

        if let estimatedTotals {
            meal.isIncomplete = estimatedTotals.isIncomplete
            meal.totalsJSON = try? JSONEncoder().encode(estimatedTotals)
        } else {
            let totals = env.nutritionEngine.totals(for: nutrientItems)
            meal.isIncomplete = totals.isIncomplete
            meal.totalsJSON = try? JSONEncoder().encode(totals)
        }

        do {
            try context.save()
            draftItems = []
            photo = nil
            dishTitle = ""
            estimatedTotals = nil
            estimateReview = nil
            withAnimation(.easeInOut) {
                env.selectedTab = .today
            }
        } catch {
            analysisError = "Impossible d'enregistrer le repas."
        }
    }

    private func fetchFridgeItems(context: NSManagedObjectContext) -> [FoodItem] {
        let request: NSFetchRequest<FoodItem> = FoodItem.fetchRequest()
        request.predicate = NSPredicate(format: "isInFridge == YES")
        return (try? context.fetch(request)) ?? []
    }

    private func estimateQuantity(for name: String) -> Double? {
        let lower = name.lowercased()
        if lower.contains("sauce") || lower.contains("vinaigrette") {
            return 30
        }
        if lower.contains("fromage") || lower.contains("cheese") {
            return 40
        }
        if lower.contains("riz") || lower.contains("pâtes") || lower.contains("pates") {
            return 180
        }
        if lower.contains("poulet") || lower.contains("viande") || lower.contains("steak") {
            return 150
        }
        if lower.contains("poisson") {
            return 140
        }
        if lower.contains("salade") || lower.contains("légume") || lower.contains("legume") {
            return 120
        }
        return 100
    }

    private func llmErrorMessage(for error: Error, fallback: String) -> String {
        guard let llmError = error as? LLMError else { return fallback }
        switch llmError {
        case .notConfigured:
            return "Clé API Gemini manquante ou invalide."
        case .networkError(let message):
            return message ?? "Erreur réseau Gemini."
        case .invalidResponse(let message):
            return message ?? "Réponse LLM invalide."
        }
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

struct MealEstimateReview: Identifiable {
    let id = UUID()
    let breakdown: LLMMealEstimate
}

private struct MealEstimateReviewSheet: View {
    @Environment(\.dismiss) private var dismiss

    let review: MealEstimateReview
    let photo: UIImage?
    let dishTitle: String
    let onCancel: () -> Void
    let onAdd: (String) -> Void

    private let columns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if let photo {
                        Image(uiImage: photo)
                            .resizable()
                            .scaledToFit()
                            .frame(height: 180)
                            .cornerRadius(14)
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        Text(dishTitle)
                            .font(.system(.title3, design: .rounded))
                            .fontWeight(.semibold)
                        if let suggested = review.breakdown.dishTitle, suggested != dishTitle {
                            Text("Suggestion IA: \(suggested)")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }

                    VStack(alignment: .leading, spacing: 10) {
                        Text("Détail des ingrédients")
                            .font(.caption)
                            .foregroundColor(.secondary)

                        ForEach(review.breakdown.items.indices, id: \.self) { index in
                            let item = review.breakdown.items[index]
                            HStack {
                                Text(item.name)
                                Spacer()
                                Text(detailText(for: item))
                                    .foregroundColor(.secondary)
                            }
                            .font(.subheadline)
                        }
                    }
                    .padding()
                    .liquidGlassCard(cornerRadius: 16)

                    VStack(alignment: .leading, spacing: 6) {
                        Text("Total estimé")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text("\(Int(review.breakdown.totals.energyKcal)) kcal")
                            .font(.system(.title2, design: .rounded))
                            .fontWeight(.bold)
                        if review.breakdown.totals.isIncomplete {
                            Text("Certaines valeurs sont approximatives.")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }

                    VStack(alignment: .leading, spacing: 12) {
                        Text("Ajouter au journal")
                            .font(.caption)
                            .foregroundColor(.secondary)

                        LazyVGrid(columns: columns, spacing: 12) {
                            ForEach(DayCategories.all, id: \.self) { category in
                                Button(category) {
                                    onAdd(category)
                                    dismiss()
                                }
                                .buttonStyle(.borderedProminent)
                            }
                        }
                    }
                }
                .padding()
            }
            .navigationTitle("Estimation IA")
            .navigationBarTitleDisplayMode(.inline)
            .liquidGlassPage()
            .safeAreaInset(edge: .bottom) {
                Color.clear.frame(height: AppConstants.tabBarInset)
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Annuler") {
                        onCancel()
                        dismiss()
                    }
                }
            }
        }
    }

    private func detailText(for item: LLMMealEstimateItem) -> String {
        let qtyText: String
        if let qty = item.quantityG {
            qtyText = "\(Int(qty)) g"
        } else {
            qtyText = "Quantité ?"
        }

        let kcalText: String
        if let kcal = item.energyKcal {
            kcalText = "\(Int(kcal)) kcal"
        } else {
            kcalText = "kcal ?"
        }

        return "\(qtyText) • \(kcalText)"
    }
}

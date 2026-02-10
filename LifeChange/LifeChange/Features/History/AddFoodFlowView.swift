import SwiftUI
import CoreData

struct AddFoodFlowView: View {
    @Environment(\.dismiss) private var dismiss

    let categoryName: String
    var targetDate: Date = Date()

    var body: some View {
        NavigationStack {
            List {
                NavigationLink("Scanner un code-barres") {
                    AddByScanView(categoryName: categoryName, targetDate: targetDate, onDone: { dismiss() })
                }

                NavigationLink("Ajout rapide (plat)") {
                    AddQuickMealView(categoryName: categoryName, targetDate: targetDate, onDone: { dismiss() })
                }

                NavigationLink("Choisir dans le Frigo") {
                    AddFromFridgeView(categoryName: categoryName, targetDate: targetDate, onDone: { dismiss() })
                }

                NavigationLink("Rechercher OpenFoodFacts") {
                    AddFromOFFSearchView(categoryName: categoryName, targetDate: targetDate, onDone: { dismiss() })
                }
            }
            .navigationTitle("Ajouter")
            .scrollContentBackground(.hidden)
            .liquidGlassPage()
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Fermer") { dismiss() }
                }
            }
        }
    }
}

struct AddByScanView: View {
    @EnvironmentObject private var env: AppEnvironment
    @Environment(\.managedObjectContext) private var context

    let categoryName: String
    var targetDate: Date = Date()
    let onDone: () -> Void

    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var product: OFFProduct?
    @State private var lastCode: String?

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                ZStack {
                    BarcodeScannerView { code in
                        handleScan(code)
                    }
                    .frame(height: 260)
                    .cornerRadius(12)
                    .glassStroke(cornerRadius: 12)

                    if isLoading {
                        ProgressView("Analyse...")
                            .padding(12)
                            .background(.ultraThinMaterial)
                            .cornerRadius(10)
                    }
                }

                if let errorMessage {
                    Text(errorMessage)
                        .foregroundColor(.red)
                }

                if let product {
                    OFFProductQuantityView(product: product, categoryName: categoryName, targetDate: targetDate, onDone: onDone)
                } else {
                    Text("Scanne un code-barres pour ajouter un aliment.")
                        .foregroundColor(.secondary)
                }
            }
            .padding()
        }
        .navigationTitle("Scanner")
        .navigationBarTitleDisplayMode(.inline)
        .liquidGlassPage()
    }

    private func handleScan(_ code: String) {
        guard lastCode != code, !isLoading, product == nil else { return }
        lastCode = code
        isLoading = true
        errorMessage = nil

        Task {
            do {
                let fetched = try await env.openFoodFacts.fetchProduct(
                    barcode: code,
                    includeEstimated: true,
                    allowV0Fallback: env.settings.enableV0Fallback
                )
                product = fetched
                if fetched == nil {
                    errorMessage = "Produit introuvable sur Open Food Facts."
                }
            } catch {
                errorMessage = "Erreur lors de la récupération du produit."
            }
            isLoading = false
        }
    }
}

struct AddFromFridgeView: View {
    @EnvironmentObject private var env: AppEnvironment
    @Environment(\.managedObjectContext) private var context

    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \FoodItem.updatedAt, ascending: false)],
        predicate: NSPredicate(format: "isInFridge == YES")
    ) private var items: FetchedResults<FoodItem>

    let categoryName: String
    var targetDate: Date = Date()
    let onDone: () -> Void

    @State private var searchText = ""

    var body: some View {
        List {
            ForEach(filteredItems, id: \.objectID) { item in
                NavigationLink {
                    FoodItemQuantityView(foodItem: item, categoryName: categoryName, targetDate: targetDate, onDone: onDone)
                        .environmentObject(env)
                        .environment(\.managedObjectContext, context)
                } label: {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(item.name)
                            .font(.headline)
                        if let brand = item.brand, !brand.isEmpty {
                            Text(brand)
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                    .padding(.vertical, 4)
                }
                .listRowBackground(Color.clear)
            }
        }
        .searchable(text: $searchText)
        .navigationTitle("Frigo")
        .navigationBarTitleDisplayMode(.inline)
        .scrollContentBackground(.hidden)
        .liquidGlassPage()
    }

    private var filteredItems: [FoodItem] {
        if searchText.isEmpty { return Array(items) }
        return items.filter { item in
            item.name.localizedCaseInsensitiveContains(searchText) ||
            (item.brand?.localizedCaseInsensitiveContains(searchText) ?? false)
        }
    }
}

struct AddFromOFFSearchView: View {
    @EnvironmentObject private var env: AppEnvironment

    let categoryName: String
    var targetDate: Date = Date()
    let onDone: () -> Void

    @State private var query = ""
    @State private var results: [OFFProduct] = []
    @State private var isLoading = false
    @State private var errorMessage: String?

    var body: some View {
        List {
            if isLoading {
                ProgressView("Recherche...")
            }

            if let errorMessage {
                Text(errorMessage)
                    .foregroundColor(.red)
            }

            ForEach(results, id: \.barcode) { product in
                NavigationLink {
                    OFFProductLoaderView(barcode: product.barcode, categoryName: categoryName, targetDate: targetDate, onDone: onDone)
                } label: {
                    HStack(spacing: 12) {
                        if let urlString = product.imageURL, let url = URL(string: urlString) {
                            AsyncImage(url: url) { image in
                                image.resizable().scaledToFill()
                            } placeholder: {
                                Color.gray.opacity(0.2)
                            }
                            .frame(width: 48, height: 48)
                            .clipped()
                            .cornerRadius(6)
                        }

                        VStack(alignment: .leading, spacing: 4) {
                            Text(product.name)
                                .font(.headline)
                            if let brands = product.brands, !brands.isEmpty {
                                Text(brands)
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                    }
                }
                .listRowBackground(Color.clear)
            }
        }
        .searchable(text: $query, prompt: "Rechercher un produit")
        .onSubmit(of: .search) {
            search()
        }
        .navigationTitle("OpenFoodFacts")
        .navigationBarTitleDisplayMode(.inline)
        .scrollContentBackground(.hidden)
        .liquidGlassPage()
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Chercher") {
                    search()
                }
                .disabled(query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isLoading)
            }
        }
    }

    private func search() {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        isLoading = true
        errorMessage = nil

        Task {
            do {
                let products = try await env.openFoodFacts.searchProducts(query: trimmed)
                results = products
                if products.isEmpty {
                    errorMessage = "Aucun résultat."
                }
            } catch {
                errorMessage = "Recherche indisponible."
            }
            isLoading = false
        }
    }
}

struct OFFProductLoaderView: View {
    @EnvironmentObject private var env: AppEnvironment

    let barcode: String
    let categoryName: String
    var targetDate: Date = Date()
    let onDone: () -> Void

    @State private var isLoading = true
    @State private var product: OFFProduct?
    @State private var errorMessage: String?

    var body: some View {
        VStack {
            if isLoading {
                ProgressView("Chargement...")
            } else if let product {
                OFFProductQuantityView(product: product, categoryName: categoryName, targetDate: targetDate, onDone: onDone)
            } else {
                Text(errorMessage ?? "Produit introuvable.")
                    .foregroundColor(.red)
            }
        }
        .padding()
        .navigationTitle("Produit")
        .navigationBarTitleDisplayMode(.inline)
        .liquidGlassPage()
        .task {
            await fetch()
        }
    }

    private func fetch() async {
        do {
            let fetched = try await env.openFoodFacts.fetchProduct(
                barcode: barcode,
                includeEstimated: true,
                allowV0Fallback: env.settings.enableV0Fallback
            )
            product = fetched
            if fetched == nil {
                errorMessage = "Produit introuvable sur Open Food Facts."
            }
        } catch {
            errorMessage = "Erreur lors de la récupération du produit."
        }
        isLoading = false
    }
}

struct OFFProductQuantityView: View {
    @EnvironmentObject private var env: AppEnvironment
    @Environment(\.managedObjectContext) private var context

    let product: OFFProduct
    let categoryName: String
    var targetDate: Date = Date()
    let onDone: () -> Void

    @State private var gramsText = "100"
    @State private var errorMessage: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 6) {
                Text(product.name)
                    .font(.headline)
                if let brands = product.brands {
                    Text(brands)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                Text("Code: \(product.barcode)")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            let standard = env.nutritionEngine.standardNutrients(
                raw: product.nutriments,
                estimated: product.nutrimentsEstimated,
                useEstimated: env.settings.useEstimatedNutrients
            )

            NutrientSummaryView(nutrients: standard)

            VStack(alignment: .leading, spacing: 6) {
                Text("Quantité (g)")
                    .font(.subheadline)
                TextField("g", text: $gramsText)
                    .keyboardType(.decimalPad)
                    .textFieldStyle(.roundedBorder)
            }

            if let errorMessage {
                Text(errorMessage)
                    .foregroundColor(.red)
            }

            Button("Ajouter") {
                addProduct()
            }
            .buttonStyle(.borderedProminent)
        }
        .padding()
        .liquidGlassPage()
    }

    private func addProduct() {
        guard let grams = MealAddHelper.parseGrams(gramsText), grams > 0 else {
            errorMessage = "Quantité invalide."
            return
        }

        let foodItem = FoodItemHelper.upsert(from: product, context: context)
        let meal = MealAddHelper.mealForDay(category: categoryName, date: targetDate, context: context)

        do {
            try MealAddHelper.addFoodItem(foodItem, grams: grams, to: meal, env: env, context: context)
            onDone()
        } catch {
            errorMessage = "Impossible d'ajouter l'aliment."
        }
    }
}

struct FoodItemQuantityView: View {
    @EnvironmentObject private var env: AppEnvironment
    @Environment(\.managedObjectContext) private var context

    let foodItem: FoodItem
    let categoryName: String
    var targetDate: Date = Date()
    let onDone: () -> Void

    @State private var gramsText = "100"
    @State private var errorMessage: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 6) {
                Text(foodItem.name)
                    .font(.headline)
                if let brand = foodItem.brand, !brand.isEmpty {
                    Text(brand)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                if let barcode = foodItem.barcode {
                    Text("Code: \(barcode)")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }

            let standard = env.nutritionEngine.standardNutrients(
                raw: foodItem.nutriments,
                estimated: foodItem.nutrimentsEstimated,
                useEstimated: env.settings.useEstimatedNutrients
            )

            NutrientSummaryView(nutrients: standard)

            VStack(alignment: .leading, spacing: 6) {
                Text("Quantité (g)")
                    .font(.subheadline)
                TextField("g", text: $gramsText)
                    .keyboardType(.decimalPad)
                    .textFieldStyle(.roundedBorder)
            }

            if let errorMessage {
                Text(errorMessage)
                    .foregroundColor(.red)
            }

            Button("Ajouter") {
                addFoodItem()
            }
            .buttonStyle(.borderedProminent)
        }
        .navigationTitle("Quantité")
        .navigationBarTitleDisplayMode(.inline)
        .padding()
        .liquidGlassPage()
    }

    private func addFoodItem() {
        guard let grams = MealAddHelper.parseGrams(gramsText), grams > 0 else {
            errorMessage = "Quantité invalide."
            return
        }

        let meal = MealAddHelper.mealForDay(category: categoryName, date: targetDate, context: context)

        do {
            try MealAddHelper.addFoodItem(foodItem, grams: grams, to: meal, env: env, context: context)
            onDone()
        } catch {
            errorMessage = "Impossible d'ajouter l'aliment."
        }
    }
}

struct AddQuickMealView: View {
    @EnvironmentObject private var env: AppEnvironment
    @Environment(\.managedObjectContext) private var context

    let categoryName: String
    var targetDate: Date = Date()
    let onDone: () -> Void

    @State private var title = ""
    @State private var kcalText = ""
    @State private var errorMessage: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("Ajout rapide")
                    .font(.system(.title3, design: .rounded))
                    .fontWeight(.semibold)

                VStack(alignment: .leading, spacing: 6) {
                    Text("Titre du plat")
                        .font(.subheadline)
                    TextField("Ex: Pates bolognaise", text: $title)
                        .textInputAutocapitalization(.words)
                        .textFieldStyle(.roundedBorder)
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("Calories (kcal)")
                        .font(.subheadline)
                    TextField("Ex: 650", text: $kcalText)
                        .keyboardType(.decimalPad)
                        .textFieldStyle(.roundedBorder)
                }

                if let errorMessage {
                    Text(errorMessage)
                        .foregroundColor(.red)
                        .font(.subheadline)
                }

                Button {
                    addQuickMeal()
                } label: {
                    Label("Ajouter le plat", systemImage: "bolt.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .padding(.top, 4)
            }
            .padding()
        }
        .navigationTitle("Ajout rapide")
        .navigationBarTitleDisplayMode(.inline)
        .scrollContentBackground(.hidden)
        .liquidGlassPage()
    }

    private func addQuickMeal() {
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedTitle.isEmpty else {
            errorMessage = "Le titre est requis."
            return
        }

        guard let kcal = MealAddHelper.parseGrams(kcalText), kcal > 0 else {
            errorMessage = "Calories invalides."
            return
        }

        do {
            try MealAddHelper.addQuickMeal(
                title: trimmedTitle,
                calories: kcal,
                category: categoryName,
                date: targetDate,
                env: env,
                context: context
            )
            onDone()
        } catch {
            errorMessage = "Impossible d'ajouter le plat."
        }
    }
}

private enum MealAddHelper {
    static func parseGrams(_ text: String) -> Double? {
        let cleaned = text.replacingOccurrences(of: ",", with: ".")
        return Double(cleaned)
    }

    static func mealForToday(category: String, context: NSManagedObjectContext) -> Meal {
        mealForDay(category: category, date: Date(), context: context)
    }

    static func mealForDay(category: String, date: Date, context: NSManagedObjectContext) -> Meal {
        let calendar = Calendar.current
        let start = calendar.startOfDay(for: date)
        let end = calendar.date(byAdding: .day, value: 1, to: start) ?? Date()

        let request: NSFetchRequest<Meal> = Meal.fetchRequest()
        request.predicate = NSPredicate(
            format: "(categoryName == %@ OR title == %@) AND date >= %@ AND date < %@",
            category, category, start as NSDate, end as NSDate
        )
        request.fetchLimit = 1

        if let existing = try? context.fetch(request).first {
            if existing.categoryName == nil {
                existing.categoryName = category
            }
            return existing
        }

        let meal = Meal(context: context)
        meal.id = UUID()
        meal.date = normalizedMealDate(for: date)
        meal.title = category
        meal.categoryName = category
        meal.isIncomplete = false
        return meal
    }

    static func addFoodItem(
        _ foodItem: FoodItem,
        grams: Double,
        to meal: Meal,
        env: AppEnvironment,
        context: NSManagedObjectContext
    ) throws {
        let item = MealItem(context: context)
        item.id = UUID()
        item.label = foodItem.name
        item.quantityGramsValue = grams
        item.quantitySource = QuantitySource.user.rawValue
        item.matchStatus = MatchStatus.confirmed.rawValue
        item.confidenceValue = nil
        item.meal = meal
        item.linkedFoodItem = foodItem

        foodItem.usageCount += 1
        foodItem.updatedAt = Date()

        let nutrients = env.nutritionEngine.standardNutrients(
            raw: foodItem.nutriments,
            estimated: foodItem.nutrimentsEstimated,
            useEstimated: env.settings.useEstimatedNutrients
        )
        item.nutrientRate = NutrientRate(fromPer100g: nutrients)

        MealTotalsHelper.updateTotals(for: meal, env: env)
        try context.save()
    }

    static func addQuickMeal(
        title: String,
        calories: Double,
        category: String,
        date: Date,
        env: AppEnvironment,
        context: NSManagedObjectContext
    ) throws {
        let meal = Meal(context: context)
        meal.id = UUID()
        meal.date = normalizedMealDate(for: date)
        meal.title = title
        meal.categoryName = category
        meal.isIncomplete = true

        let item = MealItem(context: context)
        item.id = UUID()
        item.label = title
        item.quantityGramsValue = nil
        item.quantitySource = QuantitySource.user.rawValue
        item.matchStatus = MatchStatus.pending.rawValue
        item.confidenceValue = nil
        item.meal = meal
        item.fallbackName = title

        let fallback = StandardNutrients(
            energyKcal: calories,
            proteinG: nil,
            carbsG: nil,
            fatG: nil,
            fiberG: nil,
            sugarsG: nil,
            saltG: nil
        )
        item.fallbackNutrientsJSON = try? JSONEncoder().encode(fallback)
        item.nutrientRate = nil

        MealTotalsHelper.updateTotals(for: meal, env: env)
        try context.save()
    }

    private static func normalizedMealDate(for date: Date) -> Date {
        let calendar = Calendar.current
        let day = calendar.startOfDay(for: date)
        let today = calendar.startOfDay(for: Date())
        if day == today {
            return Date()
        }
        return calendar.date(byAdding: .hour, value: 12, to: day) ?? day
    }
}

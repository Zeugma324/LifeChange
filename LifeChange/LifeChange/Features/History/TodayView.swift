import SwiftUI
import CoreData

struct TodayView: View {
    @EnvironmentObject private var env: AppEnvironment
    @Environment(\.managedObjectContext) private var context

    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \Meal.date, ascending: false)]
    ) private var meals: FetchedResults<Meal>

    @State private var addDialogCategory: String?
    @State private var addSheet: DayAddSheet?
    @State private var selectedDate = Calendar.current.startOfDay(for: Date())

    var body: some View {
        List {
                Section {
                    NavigationLink {
                        DaySummaryDetailView(meals: selectedDayMeals)
                    } label: {
                        DaySummaryCard(totals: dayTotals)
                    }
                }
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)

                ForEach(DayCategories.all, id: \.self) { category in
                    Section {
                        categoryContent(for: category)
                    } header: {
                        HStack {
                            Text(category)
                            Spacer()
                            Button("Ajouter") {
                                addDialogCategory = category
                            }
                            .font(.subheadline)
                        }
                    }
                    .listRowBackground(Color.clear)
                }

                let extraMeals = otherMeals
                if !extraMeals.isEmpty {
                    Section(header: Text("Autres")) {
                        ForEach(extraMeals, id: \.objectID) { meal in
                            let items = mealItems(for: meal)
                            if items.isEmpty {
                                Text(meal.title ?? "Repas")
                                    .foregroundColor(.secondary)
                            } else {
                                if shouldDisplayAsDish(meal, in: meal.title ?? "Repas") {
                                    MealDishHeaderRow(
                                        title: mealDisplayTitle(meal, fallback: "Repas"),
                                        ingredientCount: items.count,
                                        linkedPosition: .top
                                    )
                                    ForEach(Array(items.enumerated()), id: \.element.objectID) { index, item in
                                        mealItemLink(
                                            item,
                                            indented: true,
                                            treeNode: treeNode(at: index, total: items.count),
                                            linkedPosition: linkedPositionForIngredient(at: index, total: items.count)
                                        )
                                    }
                                } else {
                                    ForEach(items, id: \.objectID) { item in
                                        mealItemLink(item, indented: false, linkedPosition: .single)
                                    }
                                }
                            }
                        }
                    }
                    .listRowBackground(Color.clear)
                }
        }
        .scrollContentBackground(.hidden)
        .liquidGlassPage()
        .safeAreaInset(edge: .top) {
            dayNavigatorHeader
        }
        .safeAreaInset(edge: .bottom) {
            Color.clear.frame(height: AppConstants.tabBarInset + AppConstants.scrollBottomBuffer)
        }
        .confirmationDialog("Ajouter un aliment", isPresented: Binding(
            get: { addDialogCategory != nil },
            set: { if !$0 { addDialogCategory = nil } }
        )) {
            Button("Scanner un code-barres") {
                if let category = addDialogCategory {
                    addSheet = DayAddSheet(category: category, mode: .scan, date: selectedDate)
                }
                addDialogCategory = nil
            }
            Button("Ajout rapide (plat)") {
                if let category = addDialogCategory {
                    addSheet = DayAddSheet(category: category, mode: .quick, date: selectedDate)
                }
                addDialogCategory = nil
            }
            Button("Rechercher (OpenFoodFacts)") {
                if let category = addDialogCategory {
                    addSheet = DayAddSheet(category: category, mode: .search, date: selectedDate)
                }
                addDialogCategory = nil
            }
            Button("Choisir dans le Frigo") {
                if let category = addDialogCategory {
                    addSheet = DayAddSheet(category: category, mode: .fridge, date: selectedDate)
                }
                addDialogCategory = nil
            }
            Button("Annuler", role: .cancel) {}
        }
        .sheet(item: $addSheet) { selection in
            switch selection.mode {
            case .scan:
                NavigationStack {
                    AddByScanView(categoryName: selection.category, targetDate: selection.date) {
                        addSheet = nil
                    }
                    .environmentObject(env)
                    .environment(\.managedObjectContext, context)
                }
            case .quick:
                NavigationStack {
                    AddQuickMealView(categoryName: selection.category, targetDate: selection.date) {
                        addSheet = nil
                    }
                    .environmentObject(env)
                    .environment(\.managedObjectContext, context)
                }
            case .search:
                NavigationStack {
                    AddFromOFFSearchView(categoryName: selection.category, targetDate: selection.date) {
                        addSheet = nil
                    }
                    .environmentObject(env)
                    .environment(\.managedObjectContext, context)
                }
            case .fridge:
                NavigationStack {
                    AddFromFridgeView(categoryName: selection.category, targetDate: selection.date) {
                        addSheet = nil
                    }
                    .environmentObject(env)
                    .environment(\.managedObjectContext, context)
                }
            }
        }
    }

    private var selectedDayMeals: [Meal] {
        let calendar = Calendar.current
        return meals.filter { calendar.isDate($0.date, inSameDayAs: selectedDate) }
    }

    private var dayTotals: DayTotals? {
        DayTotals.from(meals: selectedDayMeals)
    }

    private func mealsForCategory(_ category: String) -> [Meal] {
        selectedDayMeals.filter { ($0.categoryName ?? $0.title) == category }
    }

    private func mealItems(for meal: Meal) -> [MealItem] {
        Array(meal.items ?? [])
            .sorted { $0.label.localizedCaseInsensitiveCompare($1.label) == .orderedAscending }
    }

    private var otherMeals: [Meal] {
        selectedDayMeals.filter { meal in
            let category = meal.categoryName ?? meal.title
            guard let category else { return true }
            return !DayCategories.all.contains(category)
        }
    }

    private var dayNavigatorHeader: some View {
        HStack {
            Button {
                shiftDay(by: -1)
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 15, weight: .semibold))
                    .frame(width: 28, height: 28)
            }
            .buttonStyle(.plain)

            Spacer()

            Text(dayLabel)
                .font(.system(.headline, design: .rounded))
                .fontWeight(.semibold)

            Spacer()

            Button {
                shiftDay(by: 1)
            } label: {
                Image(systemName: "chevron.right")
                    .font(.system(size: 15, weight: .semibold))
                    .frame(width: 28, height: 28)
            }
            .buttonStyle(.plain)
            .disabled(!canMoveToNextDay)
            .opacity(canMoveToNextDay ? 1 : 0.35)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(GlassStroke(cornerRadius: 16))
        .padding(.horizontal, 16)
        .padding(.top, 6)
    }

    private var canMoveToNextDay: Bool {
        selectedDate < Calendar.current.startOfDay(for: Date())
    }

    private var dayLabel: String {
        let calendar = Calendar.current
        if calendar.isDateInToday(selectedDate) {
            return "Aujourd'hui"
        }
        if calendar.isDateInYesterday(selectedDate) {
            return "Hier"
        }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "fr_FR")
        formatter.dateStyle = .medium
        return formatter.string(from: selectedDate)
    }

    private func shiftDay(by days: Int) {
        let calendar = Calendar.current
        guard let candidate = calendar.date(byAdding: .day, value: days, to: selectedDate) else { return }
        let start = calendar.startOfDay(for: candidate)
        let today = calendar.startOfDay(for: Date())
        selectedDate = min(start, today)
    }

    @ViewBuilder
    private func categoryContent(for category: String) -> some View {
        let categoryMeals = mealsForCategory(category)
        if categoryMeals.isEmpty {
            Text("Aucun aliment")
                .foregroundColor(.secondary)
        } else {
            ForEach(categoryMeals, id: \.objectID) { meal in
                let items = mealItems(for: meal)
                if shouldDisplayAsDish(meal, in: category) {
                    MealDishHeaderRow(
                        title: mealDisplayTitle(meal, fallback: category),
                        ingredientCount: items.count,
                        linkedPosition: items.isEmpty ? .single : .top
                    )
                    if items.isEmpty {
                        Text("Aucun ingrédient détecté")
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .padding(.leading, 18)
                    } else {
                        ForEach(Array(items.enumerated()), id: \.element.objectID) { index, item in
                            mealItemLink(
                                item,
                                indented: true,
                                treeNode: treeNode(at: index, total: items.count),
                                linkedPosition: linkedPositionForIngredient(at: index, total: items.count)
                            )
                        }
                    }
                } else if items.isEmpty {
                    Text(meal.title ?? category)
                        .foregroundColor(.secondary)
                } else {
                    ForEach(items, id: \.objectID) { item in
                        mealItemLink(item, indented: false, linkedPosition: .single)
                    }
                }
            }
        }
    }

    private func mealDisplayTitle(_ meal: Meal, fallback: String) -> String {
        let trimmed = (meal.title ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? fallback : trimmed
    }

    private func shouldDisplayAsDish(_ meal: Meal, in category: String) -> Bool {
        if meal.photoLocalPath != nil { return true }
        let trimmedTitle = (meal.title ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmedTitle.isEmpty { return false }
        return trimmedTitle.compare(category, options: [.caseInsensitive, .diacriticInsensitive]) != .orderedSame
    }

    private func mealItemLink(
        _ item: MealItem,
        indented: Bool,
        treeNode: MealTreeNode? = nil,
        linkedPosition: LinkedRowPosition = .single
    ) -> some View {
        NavigationLink {
            MealItemEditView(mealItem: item)
                .environmentObject(env)
                .environment(\.managedObjectContext, context)
        } label: {
            MealItemRow(
                item: item,
                indented: indented,
                treeNode: treeNode,
                linkedPosition: linkedPosition
            )
        }
        .swipeActions(edge: .trailing) {
            Button(role: .destructive) {
                deleteMealItem(item)
            } label: {
                Label("Supprimer", systemImage: "trash")
            }
        }
    }

    private func treeNode(at index: Int, total: Int) -> MealTreeNode {
        index == total - 1 ? .last : .branch
    }

    private func linkedPositionForIngredient(at index: Int, total: Int) -> LinkedRowPosition {
        index == total - 1 ? .bottom : .middle
    }

    private func deleteMealItem(_ item: MealItem, save: Bool = true) {
        let meal = item.meal
        context.delete(item)
        MealTotalsHelper.updateTotals(for: meal, env: env)

        if let remaining = meal.items, remaining.filter({ !$0.isDeleted }).isEmpty {
            context.delete(meal)
        }

        if save {
            try? context.save()
        }
    }
}

private struct DayAddSheet: Identifiable {
    let id = UUID()
    let category: String
    let mode: DayAddMode
    let date: Date
}

private enum DayAddMode {
    case scan
    case quick
    case search
    case fridge
}

private struct MealItemRow: View {
    @EnvironmentObject private var env: AppEnvironment
    let item: MealItem
    var indented = false
    var treeNode: MealTreeNode? = nil
    var linkedPosition: LinkedRowPosition = .single

    var body: some View {
        HStack(spacing: 8) {
            if indented {
                Text(treeNode?.symbol ?? "└─")
                    .font(.system(.caption, design: .monospaced))
                    .foregroundColor(.secondary)
                    .frame(width: 24, alignment: .leading)
            }

            Text(item.label)
                .font(.subheadline)
            Spacer()
            Text(detailText)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding(.vertical, 6)
        .padding(.horizontal, 8)
        .padding(.leading, indented ? 12 : 0)
        .modifier(LinkedMealRowModifier(position: linkedPosition))
    }

    private var quantityText: String? {
        guard let grams = item.quantityGramsValue else { return nil }
        return String(format: "%.0f g", grams)
    }

    private var detailText: String {
        let kcal = kcalText ?? "— kcal"
        if let qty = quantityText {
            return "\(qty) • \(kcal)"
        }
        return kcal
    }

    private var kcalText: String? {
        guard let grams = item.quantityGramsValue else {
            if let fallbackKcal = item.fallbackNutrients?.energyKcal {
                return String(format: "%.0f kcal", fallbackKcal)
            }
            return nil
        }

        if let linked = item.linkedFoodItem {
            let nutrients = env.nutritionEngine.standardNutrients(
                raw: linked.nutriments,
                estimated: linked.nutrimentsEstimated,
                useEstimated: env.settings.useEstimatedNutrients
            )
            if let kcalPer100 = nutrients.energyKcal {
                let kcal = kcalPer100 * grams / 100.0
                return String(format: "%.0f kcal", kcal)
            }
        }

        if let fallback = item.fallbackNutrients, let kcalPer100 = fallback.energyKcal {
            let kcal = kcalPer100 * grams / 100.0
            return String(format: "%.0f kcal", kcal)
        }

        return nil
    }
}

private struct MealDishHeaderRow: View {
    let title: String
    let ingredientCount: Int
    var linkedPosition: LinkedRowPosition = .single

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "fork.knife.circle.fill")
                .font(.title3)
                .foregroundColor(.accentColor)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.headline)
                Text(ingredientLabel)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Spacer()
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 10)
        .modifier(LinkedMealRowModifier(position: linkedPosition))
    }

    private var ingredientLabel: String {
        if ingredientCount <= 1 {
            return "1 ingrédient"
        }
        return "\(ingredientCount) ingrédients"
    }
}

private enum MealTreeNode {
    case branch
    case last

    var symbol: String {
        switch self {
        case .branch:
            return "├─"
        case .last:
            return "└─"
        }
    }
}

private enum LinkedRowPosition {
    case single
    case top
    case middle
    case bottom
}

private struct LinkedMealRowModifier: ViewModifier {
    @Environment(\.colorScheme) private var colorScheme
    let position: LinkedRowPosition

    func body(content: Content) -> some View {
        content
            .background(.ultraThinMaterial, in: rowShape)
            .overlay(
                rowShape
                    .stroke(
                        colorScheme == .dark ? Color.white.opacity(0.12) : Color.white.opacity(0.25),
                        lineWidth: 1
                    )
            )
            .shadow(color: shadowColor, radius: shadowRadius, x: 0, y: 6)
            .padding(.top, overlapTop)
    }

    private var shadowColor: Color {
        switch position {
        case .single, .top:
            return Color.black.opacity(colorScheme == .dark ? 0.32 : 0.08)
        case .middle, .bottom:
            return Color.clear
        }
    }

    private var shadowRadius: CGFloat {
        switch position {
        case .single, .top:
            return 10
        case .middle, .bottom:
            return 0
        }
    }

    private var overlapTop: CGFloat {
        switch position {
        case .middle, .bottom:
            return -6
        case .single, .top:
            return 0
        }
    }

    private var rowShape: UnevenRoundedRectangle {
        let r: CGFloat = 14
        switch position {
        case .single:
            return UnevenRoundedRectangle(cornerRadii: .init(topLeading: r, bottomLeading: r, bottomTrailing: r, topTrailing: r), style: .continuous)
        case .top:
            return UnevenRoundedRectangle(cornerRadii: .init(topLeading: r, bottomLeading: 4, bottomTrailing: 4, topTrailing: r), style: .continuous)
        case .middle:
            return UnevenRoundedRectangle(cornerRadii: .init(topLeading: 4, bottomLeading: 4, bottomTrailing: 4, topTrailing: 4), style: .continuous)
        case .bottom:
            return UnevenRoundedRectangle(cornerRadii: .init(topLeading: 4, bottomLeading: r, bottomTrailing: r, topTrailing: 4), style: .continuous)
        }
    }
}

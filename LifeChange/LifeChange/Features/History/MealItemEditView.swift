import SwiftUI
import CoreData

struct MealItemEditView: View {
    @EnvironmentObject private var env: AppEnvironment
    @Environment(\.managedObjectContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme

    @ObservedObject var mealItem: MealItem

    @State private var gramsText: String
    @State private var labelText: String
    @State private var errorMessage: String?
    @State private var isEditingMacros = false
    @State private var energyKcalText = ""
    @State private var proteinText = ""
    @State private var carbsText = ""
    @State private var fatText = ""
    @State private var showMacroInfo = false
    @State private var lastGrams: Double?
    @State private var lastNonZeroGrams: Double?
    @State private var nutrientRate: NutrientRate?
    @State private var isApplyingRate = false

    private var portionNutrients: StandardNutrients? {
        guard let grams = mealItem.quantityGramsValue else { return nil }

        if let linked = mealItem.linkedFoodItem {
            let nutrients = env.nutritionEngine.standardNutrients(
                raw: linked.nutriments,
                estimated: linked.nutrimentsEstimated,
                useEstimated: env.settings.useEstimatedNutrients
            )
            return portion(from: nutrients, grams: grams)
        }

        if let fallback = mealItem.fallbackNutrients {
            return portion(from: fallback, grams: grams)
        }

        return nil
    }

    init(mealItem: MealItem) {
        self.mealItem = mealItem
        _gramsText = State(initialValue: Self.format(mealItem.quantityGramsValue))
        _labelText = State(initialValue: mealItem.label)
    }

    var body: some View {
        Form {
            if mealItem.linkedFoodItem == nil {
                Section(header: Text("Nom")) {
                    TextField("Nom", text: $labelText)
                }
                .listRowBackground(Color.clear)
            }

            if let linked = mealItem.linkedFoodItem {
                Section(header: Text("Aliment")) {
                    NavigationLink("Modifier l'aliment") {
                        FoodItemEditView(foodItem: linked)
                            .environmentObject(env)
                            .environment(\.managedObjectContext, context)
                    }
                }
                .listRowBackground(Color.clear)
            }

            Section {
                VStack(spacing: 16) {
                    ZStack(alignment: .topTrailing) {
                        HStack {
                            Text("Kcal et macronutriments")
                                .font(.subheadline)
                                .fontWeight(.semibold)
                            Spacer()
                            Button {
                                showMacroInfo.toggle()
                            } label: {
                                Image(systemName: "questionmark.circle")
                                    .foregroundColor(.secondary)
                            }
                            .buttonStyle(.plain)
                            .padding(.trailing, 2)
                        }

                        if showMacroInfo {
                            TooltipBubble(
                                title: "Comment c'est calculé",
                                message: "Calories = données produit/IA. Le pie chart utilise P×4, G×4, L×9."
                            )
                            .padding(.top, 24)
                            .padding(.trailing, 4)
                        }
                    }

                    if let nutrients = displayNutrients, shouldShowChart(for: nutrients) {
                        MacroPieChart(
                            proteinG: nutrients.proteinG,
                            carbsG: nutrients.carbsG,
                            fatG: nutrients.fatG,
                            centerKcal: displayKcal(for: nutrients)
                        )
                    }

                    if let nutrients = displayNutrients {
                        MacroStatsGrid(nutrients: nutrients)
                    } else {
                        Text("Données indisponibles.")
                            .foregroundColor(.secondary)
                    }

                    HStack {
                        Text("Quantité (g)")
                            .font(.subheadline)
                        Spacer()
                        TextField("g", text: $gramsText)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .submitLabel(.done)
                    }

                    HStack {
                        Spacer()
                        Button(isEditingMacros ? "Terminer" : "Modifier les macros") {
                            if isEditingMacros {
                                if let grams = Self.parseNumber(gramsText), grams > 0 {
                                    updateRateFromTexts()
                                }
                                isEditingMacros = false
                            } else {
                                isEditingMacros = true
                            }
                        }
                        .font(.caption)
                        .buttonStyle(.plain)
                    }

                    if isEditingMacros {
                        MacroEditorGrid(
                            energyKcal: $energyKcalText,
                            protein: $proteinText,
                            carbs: $carbsText,
                            fat: $fatText
                        )
                        .padding(10)
                        .background(
                            colorScheme == .dark ? Color.white.opacity(0.04) : Color.white.opacity(0.14),
                            in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                        )
                        .overlay(GlassStroke(cornerRadius: 12))
                    }
                }
                .padding(.vertical, 8)
                .liquidGlassCard(cornerRadius: 16)
            }
            .listRowBackground(Color.clear)

            if let errorMessage {
                Section {
                    Text(errorMessage)
                        .foregroundColor(.red)
                }
                .listRowBackground(Color.clear)
            }
        }
        .navigationTitle("Modifier")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            lastGrams = Self.parseNumber(gramsText)
            if let lastGrams, lastGrams > 0 {
                lastNonZeroGrams = lastGrams
            }
            if let storedRate = mealItem.nutrientRate {
                nutrientRate = storedRate
            } else if let base = baseNutrientsPer100g {
                nutrientRate = NutrientRate(fromPer100g: base)
            } else if let grams = Self.parseNumber(gramsText), grams > 0 {
                nutrientRate = NutrientRate(fromTextsAt: grams, kcalText: energyKcalText, proteinText: proteinText, carbsText: carbsText, fatText: fatText)
            }
            if let grams = Self.parseNumber(gramsText), let rate = nutrientRate {
                applyRate(rate, grams: grams)
            } else {
                syncMacroFields()
            }
        }
        .onChange(of: gramsText) {
            handleGramsChange()
        }
        .onChange(of: energyKcalText) {
            updateRateFromTexts()
        }
        .onChange(of: proteinText) {
            updateRateFromTexts()
        }
        .onChange(of: carbsText) {
            updateRateFromTexts()
        }
        .onChange(of: fatText) {
            updateRateFromTexts()
        }
        .scrollContentBackground(.hidden)
        .liquidGlassPage()
        .scrollDismissesKeyboard(.interactively)
        .onTapGesture {
            if showMacroInfo {
                showMacroInfo = false
            }
            hideKeyboard()
        }
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Enregistrer") {
                    save()
                }
            }
        }
    }

    private func save() {
        guard let grams = Self.parseNumber(gramsText), grams > 0 else {
            errorMessage = "Quantite invalide."
            return
        }

        let hadQuantity = mealItem.quantityGramsValue != nil
        mealItem.quantityGramsValue = grams

        if mealItem.linkedFoodItem == nil {
            let trimmed = labelText.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmed.isEmpty {
                mealItem.label = trimmed
            }

            if !hadQuantity, let fallback = mealItem.fallbackNutrients {
                let factor = 100.0 / grams
                let scaled = StandardNutrients(
                    energyKcal: fallback.energyKcal.map { $0 * factor },
                    proteinG: fallback.proteinG.map { $0 * factor },
                    carbsG: fallback.carbsG.map { $0 * factor },
                    fatG: fallback.fatG.map { $0 * factor },
                    fiberG: fallback.fiberG.map { $0 * factor },
                    sugarsG: fallback.sugarsG.map { $0 * factor },
                    saltG: fallback.saltG.map { $0 * factor }
                )
                mealItem.fallbackNutrientsJSON = try? JSONEncoder().encode(scaled)
            }
        }

        if let macros = editedMacros(for: grams) {
            if let linked = mealItem.linkedFoodItem {
                var nutriments = linked.nutriments
                set(&nutriments, key: "energy-kcal_100g", value: macros.energyKcal)
                set(&nutriments, key: "proteins_100g", value: macros.proteinG)
                set(&nutriments, key: "carbohydrates_100g", value: macros.carbsG)
                set(&nutriments, key: "fat_100g", value: macros.fatG)
                linked.nutrimentsJSON = JSONUtils.data(from: nutriments) ?? Data()
                linked.updatedAt = Date()
                MealTotalsHelper.updateTotals(for: linked, env: env)
            } else {
                mealItem.fallbackNutrientsJSON = try? JSONEncoder().encode(macros)
            }
        }

        if let rate = nutrientRate {
            mealItem.nutrientRate = rate
        } else if let base = baseNutrientsPer100g, let rate = NutrientRate(fromPer100g: base) {
            mealItem.nutrientRate = rate
        }

        MealTotalsHelper.updateTotals(for: mealItem.meal, env: env)

        do {
            try context.save()
            dismiss()
        } catch {
            errorMessage = "Impossible d'enregistrer."
        }
    }

    private static func parseNumber(_ text: String) -> Double? {
        let cleaned = text.replacingOccurrences(of: ",", with: ".")
        return Double(cleaned)
    }

    private static func format(_ value: Double?) -> String {
        guard let value else { return "" }
        return String(format: "%.0f", value)
    }

    private func portion(from nutrients: StandardNutrients, grams: Double) -> StandardNutrients {
        let factor = grams / 100.0
        return StandardNutrients(
            energyKcal: nutrients.energyKcal.map { $0 * factor },
            proteinG: nutrients.proteinG.map { $0 * factor },
            carbsG: nutrients.carbsG.map { $0 * factor },
            fatG: nutrients.fatG.map { $0 * factor },
            fiberG: nutrients.fiberG.map { $0 * factor },
            sugarsG: nutrients.sugarsG.map { $0 * factor },
            saltG: nutrients.saltG.map { $0 * factor }
        )
    }

    private func displayKcal(for nutrients: StandardNutrients) -> Double {
        if let kcal = nutrients.energyKcal { return kcal }
        let p = (nutrients.proteinG ?? 0) * 4
        let c = (nutrients.carbsG ?? 0) * 4
        let f = (nutrients.fatG ?? 0) * 9
        return p + c + f
    }

    private var displayNutrients: StandardNutrients? {
        guard let grams = Self.parseNumber(gramsText), grams >= 0 else { return nil }
        if let rate = nutrientRate {
            return rate.portion(for: grams)
        }
        if let base = baseNutrientsPer100g {
            return portion(from: base, grams: grams)
        }
        return nil
    }

    private func syncMacroFields() {
        guard let grams = Self.parseNumber(gramsText), grams >= 0 else { return }
        if let rate = nutrientRate {
            applyRate(rate, grams: grams)
            return
        }
        if let base = baseNutrientsPer100g, let rate = NutrientRate(fromPer100g: base) {
            nutrientRate = rate
            applyRate(rate, grams: grams)
        }
    }

    private func updateRateFromTexts() {
        guard !isApplyingRate else { return }
        guard isEditingMacros else { return }
        guard let grams = Self.parseNumber(gramsText), grams > 0 else { return }
        if let rate = NutrientRate(fromTextsAt: grams, kcalText: energyKcalText, proteinText: proteinText, carbsText: carbsText, fatText: fatText) {
            nutrientRate = rate
        }
    }

    private func editedMacros(for grams: Double) -> StandardNutrients? {
        if let rate = nutrientRate {
            return rate.per100g()
        }
        let kcal = Self.parseNumber(energyKcalText)
        let protein = Self.parseNumber(proteinText)
        let carbs = Self.parseNumber(carbsText)
        let fat = Self.parseNumber(fatText)
        if kcal == nil && protein == nil && carbs == nil && fat == nil { return nil }
        guard grams > 0 else { return nil }
        let factor = 100.0 / grams
        return StandardNutrients(
            energyKcal: kcal.map { $0 * factor },
            proteinG: protein.map { $0 * factor },
            carbsG: carbs.map { $0 * factor },
            fatG: fat.map { $0 * factor },
            fiberG: nil,
            sugarsG: nil,
            saltG: nil
        )
    }

    private var baseNutrientsPer100g: StandardNutrients? {
        if let linked = mealItem.linkedFoodItem {
            return env.nutritionEngine.standardNutrients(
                raw: linked.nutriments,
                estimated: linked.nutrimentsEstimated,
                useEstimated: env.settings.useEstimatedNutrients
            )
        }
        return mealItem.fallbackNutrients
    }

    private func handleGramsChange() {
        guard let newGrams = Self.parseNumber(gramsText) else { return }
        if newGrams > 0 {
            lastNonZeroGrams = newGrams
        }

        if newGrams >= 0 {
            if (nutrientRate == nil || nutrientRate?.isZero == true),
               let base = baseNutrientsPer100g,
               base.hasAnyPositiveMacro {
                nutrientRate = NutrientRate(fromPer100g: base)
            }

            if let rate = nutrientRate {
                applyRate(rate, grams: newGrams)
            }

            lastGrams = newGrams
        }
    }

    private func shouldShowChart(for nutrients: StandardNutrients) -> Bool {
        let p = nutrients.proteinG ?? 0
        let c = nutrients.carbsG ?? 0
        let f = nutrients.fatG ?? 0
        return p > 0 || c > 0 || f > 0
    }

    private func applyRate(_ rate: NutrientRate, grams: Double) {
        isApplyingRate = true
        defer { isApplyingRate = false }
        let portion = rate.portion(for: grams)
        if let kcal = portion.energyKcal {
            energyKcalText = Self.format(kcal)
        }
        if let protein = portion.proteinG {
            proteinText = Self.format(protein)
        }
        if let carbs = portion.carbsG {
            carbsText = Self.format(carbs)
        }
        if let fat = portion.fatG {
            fatText = Self.format(fat)
        }
        if grams == 0 {
            if rate.energyKcalPerG != nil { energyKcalText = "0" }
            if rate.proteinPerG != nil { proteinText = "0" }
            if rate.carbsPerG != nil { carbsText = "0" }
            if rate.fatPerG != nil { fatText = "0" }
        }
    }

    private func set(_ nutriments: inout [String: Any], key: String, value: Double?) {
        if let value {
            nutriments[key] = value
        } else {
            nutriments.removeValue(forKey: key)
        }
    }
}

private struct MacroPieChart: View {
    let proteinG: Double?
    let carbsG: Double?
    let fatG: Double?
    let centerKcal: Double

    @State private var selected: MacroType?

    private enum MacroType: String {
        case protein = "Protéines"
        case carbs = "Glucides"
        case fat = "Lipides"
    }

    private struct MacroSegment: Identifiable {
        let id = UUID()
        let type: MacroType
        let grams: Double
        let kcal: Double
        let color: Color
    }

    private var segments: [MacroSegment] {
        var result: [MacroSegment] = []
        if let grams = proteinG, grams > 0 {
            result.append(MacroSegment(type: .protein, grams: grams, kcal: grams * 4, color: Color.blue.opacity(0.8)))
        }
        if let grams = carbsG, grams > 0 {
            result.append(MacroSegment(type: .carbs, grams: grams, kcal: grams * 4, color: Color.orange.opacity(0.8)))
        }
        if let grams = fatG, grams > 0 {
            result.append(MacroSegment(type: .fat, grams: grams, kcal: grams * 9, color: Color.pink.opacity(0.8)))
        }
        return result
    }

    private var totalKcal: Double {
        let total = segments.reduce(0) { $0 + $1.kcal }
        return max(total, 0.01)
    }

    var body: some View {
        ZStack {
            Circle()
                .fill(Color.gray.opacity(0.15))
                .frame(width: 140, height: 140)

            ForEach(sliceAngles()) { slice in
                PieSlice(startAngle: slice.startAngle, endAngle: slice.endAngle)
                    .fill(slice.segment.color)
                    .contentShape(PieSlice(startAngle: slice.startAngle, endAngle: slice.endAngle))
                    .onTapGesture {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            selected = slice.segment.type
                        }
                    }
            }

            Circle()
                .fill(Color(.systemBackground).opacity(0.9))
                .frame(width: 70, height: 70)

            VStack(spacing: 2) {
                Text("Macros")
                    .font(.caption2)
                    .foregroundColor(.secondary)
                Text("\(Int(centerKcal)) kcal")
                    .font(.caption)
                    .fontWeight(.semibold)
            }
        }
        .frame(maxWidth: .infinity)
        .overlay(alignment: .top) {
            if let selected, let segment = segments.first(where: { $0.type == selected }) {
                VStack(spacing: 2) {
                    Text(segment.type.rawValue)
                        .font(.caption)
                        .fontWeight(.semibold)
                    Text("\(Int(segment.grams)) g • \(Int(segment.kcal)) kcal")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
                .padding(8)
                .background(.ultraThinMaterial)
                .cornerRadius(10)
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
    }

    private struct SliceAngle: Identifiable {
        let id = UUID()
        let segment: MacroSegment
        let startAngle: Angle
        let endAngle: Angle
    }

    private func sliceAngles() -> [SliceAngle] {
        var result: [SliceAngle] = []
        var start: Double = 0
        for segment in segments {
            let end = start + (segment.kcal / totalKcal) * 360
            result.append(
                SliceAngle(
                    segment: segment,
                    startAngle: .degrees(start),
                    endAngle: .degrees(end)
                )
            )
            start = end
        }
        return result
    }
}

private struct PieSlice: Shape {
    var startAngle: Angle
    var endAngle: Angle

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let radius = min(rect.width, rect.height) / 2
        path.move(to: center)
        path.addArc(center: center, radius: radius, startAngle: startAngle, endAngle: endAngle, clockwise: false)
        path.closeSubpath()
        return path
    }
}

private struct MacroStatsGrid: View {
    let nutrients: StandardNutrients

    private var computedKcal: Double? {
        if let kcal = nutrients.energyKcal { return kcal }
        let p = (nutrients.proteinG ?? 0) * 4
        let c = (nutrients.carbsG ?? 0) * 4
        let f = (nutrients.fatG ?? 0) * 9
        return p + c + f
    }

    var body: some View {
        let columns = [GridItem(.flexible()), GridItem(.flexible())]
        LazyVGrid(columns: columns, spacing: 12) {
            MacroStatCell(title: "Calories", value: computedKcal, suffix: "kcal")
            MacroStatCell(title: "Protéines", value: nutrients.proteinG, suffix: "g")
            MacroStatCell(title: "Glucides", value: nutrients.carbsG, suffix: "g")
            MacroStatCell(title: "Lipides", value: nutrients.fatG, suffix: "g")
        }
    }
}

private struct MacroStatCell: View {
    let title: String
    let value: Double?
    let suffix: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
            Text(value.map { String(format: "%.0f %@", $0, suffix) } ?? "—")
                .font(.headline)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(GlassStroke(cornerRadius: 12))
    }
}

private struct MacroEditorGrid: View {
    @Binding var energyKcal: String
    @Binding var protein: String
    @Binding var carbs: String
    @Binding var fat: String

    var body: some View {
        let columns = [GridItem(.flexible()), GridItem(.flexible())]
        LazyVGrid(columns: columns, spacing: 12) {
            MacroEditorField(title: "Calories", placeholder: "kcal", text: $energyKcal)
            MacroEditorField(title: "Protéines", placeholder: "g", text: $protein)
            MacroEditorField(title: "Glucides", placeholder: "g", text: $carbs)
            MacroEditorField(title: "Lipides", placeholder: "g", text: $fat)
        }
    }
}

private struct MacroEditorField: View {
    @Environment(\.colorScheme) private var colorScheme
    let title: String
    let placeholder: String
    @Binding var text: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
            TextField(placeholder, text: $text)
                .keyboardType(.decimalPad)
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .background(
                    colorScheme == .dark ? Color.white.opacity(0.06) : Color.white.opacity(0.75),
                    in: RoundedRectangle(cornerRadius: 10, style: .continuous)
                )
                .overlay(GlassStroke(cornerRadius: 10))
        }
    }
}

private struct TooltipBubble: View {
    let title: String
    let message: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption)
                .fontWeight(.semibold)
            Text(message)
                .font(.caption2)
                .foregroundColor(.secondary)
        }
        .padding(8)
        .background(.ultraThinMaterial)
        .cornerRadius(10)
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(Color.white.opacity(0.2), lineWidth: 1)
        )
        .transition(.opacity)
    }
}

private extension View {
    func hideKeyboard() {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }
}

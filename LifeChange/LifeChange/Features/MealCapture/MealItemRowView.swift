import SwiftUI

struct MealItemRowView: View {
    @Binding var item: MealItemDraft
    var onPickFromFridge: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(item.name)
                    .font(.headline)
                Spacer()
                Text("Conf. \(String(format: "%.2f", item.confidence))")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            HStack {
                Text("Quantité (g)")
                TextField("g", text: quantityText)
                    .keyboardType(.decimalPad)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 80)
            }

            matchSection
        }
        .padding()
        .background(.thinMaterial)
        .cornerRadius(12)
    }

    private var quantityText: Binding<String> {
        Binding<String>(
            get: {
                if let grams = item.quantityGrams {
                    return String(format: "%.0f", grams)
                }
                return ""
            },
            set: { value in
                let cleaned = value.replacingOccurrences(of: ",", with: ".")
                if let grams = Double(cleaned) {
                    item.quantityGrams = grams
                    item.quantitySource = .user
                } else {
                    item.quantityGrams = nil
                }
            }
        )
    }

    @ViewBuilder
    private var matchSection: some View {
        if let linked = item.linkedFoodItem {
            HStack {
                Text("Associé à: \(linked.name)")
                Spacer()
                Button("Changer") {
                    onPickFromFridge()
                }
            }
            .font(.subheadline)
        } else if let suggested = item.suggestedFoodItem {
            VStack(alignment: .leading, spacing: 6) {
                Text("Associer à \(suggested.name) ?")
                    .font(.subheadline)
                HStack {
                    Button("Oui") {
                        item.linkedFoodItem = suggested
                        item.matchStatus = .confirmed
                    }
                    .buttonStyle(.borderedProminent)

                    Button("Non") {
                        onPickFromFridge()
                    }
                    .buttonStyle(.bordered)
                }
                if let reason = item.matchReason {
                    Text(reason)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
        } else {
            HStack {
                Text("Aucun match proposé")
                    .font(.subheadline)
                Spacer()
                Button("Choisir dans le Frigo") {
                    onPickFromFridge()
                }
            }
        }
    }
}

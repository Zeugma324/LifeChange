import SwiftUI

struct MealItemRowView: View {
    @Binding var item: MealItemDraft
    var onPickFromFridge: () -> Void
    var onLookup: () -> Void
    var onDelete: () -> Void
    @State private var showingActions = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(item.name)
                    .font(.headline)
                Spacer()
                Text("Conf. \(String(format: "%.2f", item.confidence))")
                    .font(.caption)
                    .foregroundColor(.secondary)
                Button {
                    onDelete()
                } label: {
                    Image(systemName: "trash")
                        .foregroundColor(.red)
                }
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
        .liquidGlassCard(cornerRadius: 16)
        .confirmationDialog("Associer un aliment", isPresented: $showingActions) {
            Button("Choisir dans le Frigo") {
                onPickFromFridge()
            }
            Button("Scanner / Recherche") {
                onLookup()
            }
            Button("Annuler", role: .cancel) {}
        }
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
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                Spacer()
                Button {
                    showingActions = true
                } label: {
                    Image(systemName: "chevron.right")
                        .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)
            }
        } else if let suggested = item.suggestedFoodItem {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 8) {
                    Text("Suggestion: \(suggested.name)")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    Button("Utiliser") {
                        item.linkedFoodItem = suggested
                        item.matchStatus = .confirmed
                    }
                    .font(.caption)
                    .buttonStyle(.borderless)
                }
                if let reason = item.matchReason {
                    Text(reason)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                HStack {
                    Spacer()
                    Button {
                        showingActions = true
                    } label: {
                        Image(systemName: "chevron.right")
                            .foregroundColor(.secondary)
                    }
                    .buttonStyle(.plain)
                }
            }
        } else {
            HStack {
                Text("Aucun match proposé")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                Spacer()
                Button {
                    showingActions = true
                } label: {
                    Image(systemName: "chevron.right")
                        .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)
            }
        }
    }
}

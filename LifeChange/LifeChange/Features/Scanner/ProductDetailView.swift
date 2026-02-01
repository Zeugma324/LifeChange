import SwiftUI

struct ProductDetailView: View {
    @EnvironmentObject private var env: AppEnvironment

    let product: OFFProduct
    let onAdd: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 12) {
                if let urlString = product.imageURL, let url = URL(string: urlString) {
                    AsyncImage(url: url) { image in
                        image.resizable().scaledToFill()
                    } placeholder: {
                        Color.gray.opacity(0.2)
                    }
                    .frame(width: 90, height: 90)
                    .clipped()
                    .cornerRadius(8)
                }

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
                Spacer()
            }

            let standard = env.nutritionEngine.standardNutrients(
                raw: product.nutriments,
                estimated: product.nutrimentsEstimated,
                useEstimated: env.settings.useEstimatedNutrients
            )

            NutrientSummaryView(nutrients: standard)

            if let estimated = product.nutrimentsEstimated, !estimated.isEmpty {
                Text("Nutriments estimés disponibles")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Button(action: onAdd) {
                Text("Ajouter au Frigo")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
        }
        .padding()
        .background(.thinMaterial)
        .cornerRadius(12)
    }
}

struct NutrientSummaryView: View {
    let nutrients: StandardNutrients

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            nutrientRow("kcal", nutrients.energyKcal)
            nutrientRow("Protéines (g)", nutrients.proteinG)
            nutrientRow("Glucides (g)", nutrients.carbsG)
            nutrientRow("Lipides (g)", nutrients.fatG)
            nutrientRow("Fibres (g)", nutrients.fiberG)
            nutrientRow("Sucres (g)", nutrients.sugarsG)
            nutrientRow("Sel (g)", nutrients.saltG)
        }
    }

    private func nutrientRow(_ label: String, _ value: Double?) -> some View {
        HStack {
            Text(label)
            Spacer()
            Text(value.map { String(format: "%.2f", $0) } ?? "—")
                .foregroundColor(.secondary)
        }
        .font(.subheadline)
    }
}

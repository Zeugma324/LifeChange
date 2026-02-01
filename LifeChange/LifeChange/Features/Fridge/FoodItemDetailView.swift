import SwiftUI

struct FoodItemDetailView: View {
    @EnvironmentObject private var env: AppEnvironment

    let foodItem: FoodItem

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .top, spacing: 12) {
                    if let localPath = foodItem.imageLocalPath,
                       let image = env.fileStore.loadImage(at: localPath) {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFill()
                            .frame(width: 90, height: 90)
                            .clipped()
                            .cornerRadius(8)
                    } else if let urlString = foodItem.imageURL, let url = URL(string: urlString) {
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
                        Text(foodItem.name)
                            .font(.headline)
                        if let brand = foodItem.brand {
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
                    Spacer()
                }

                let standard = env.nutritionEngine.standardNutrients(
                    raw: foodItem.nutriments,
                    estimated: foodItem.nutrimentsEstimated,
                    useEstimated: env.settings.useEstimatedNutrients
                )

                NutrientSummaryView(nutrients: standard)
            }
            .padding()
        }
        .navigationTitle("Fiche produit")
    }
}

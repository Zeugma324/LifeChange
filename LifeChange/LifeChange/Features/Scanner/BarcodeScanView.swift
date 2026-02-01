import SwiftUI

struct BarcodeScanView: View {
    @EnvironmentObject private var env: AppEnvironment
    @Environment(\.managedObjectContext) private var context
    @StateObject private var viewModel = ScanViewModel()

    var body: some View {
        NavigationView {
            VStack(spacing: 16) {
                ZStack {
                    BarcodeScannerView { code in
                        viewModel.handleScan(code: code, env: env, context: context)
                    }
                    .frame(height: 260)
                    .cornerRadius(12)
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.white.opacity(0.3), lineWidth: 1))

                    if viewModel.isLoading {
                        ProgressView("Analyse...")
                            .padding(12)
                            .background(.ultraThinMaterial)
                            .cornerRadius(10)
                    }
                }

                if let error = viewModel.errorMessage {
                    Text(error)
                        .foregroundColor(.red)

                    NavigationLink {
                        NutritionLabelCaptureView()
                    } label: {
                        Text("Créer un produit via photo")
                    }
                }

                if let item = viewModel.existingFoodItem {
                    FoodItemDetailView(foodItem: item)
                } else if let product = viewModel.offProduct {
                    ProductDetailView(product: product) {
                        viewModel.addToFridge(product: product, context: context)
                    }
                } else {
                    Text("Scanne un code-barres pour récupérer un produit.")
                        .foregroundColor(.secondary)
                }

                Spacer()
            }
            .padding()
            .navigationTitle("Scanner")
        }
    }
}

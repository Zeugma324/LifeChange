import SwiftUI

struct BarcodeScanView: View {
    @EnvironmentObject private var env: AppEnvironment
    @Environment(\.managedObjectContext) private var context
    @StateObject private var viewModel = ScanViewModel()

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    ZStack {
                        BarcodeScannerView { code in
                            viewModel.handleScan(code: code, env: env, context: context)
                        }
                        .frame(height: 260)
                        .cornerRadius(12)
                        .glassStroke(cornerRadius: 12)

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
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding()
            .navigationTitle("Scanner")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

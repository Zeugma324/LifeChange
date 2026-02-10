import SwiftUI

struct FoodLookupView: View {
    enum Mode: String, CaseIterable, Identifiable {
        case scan = "Scanner"
        case search = "Recherche"

        var id: String { rawValue }
    }

    @EnvironmentObject private var env: AppEnvironment
    @Environment(\.dismiss) private var dismiss

    let initialMode: Mode
    let onSelect: (OFFProduct) -> Void

    @State private var mode: Mode

    init(initialMode: Mode = .scan, onSelect: @escaping (OFFProduct) -> Void) {
        self.initialMode = initialMode
        self.onSelect = onSelect
        _mode = State(initialValue: initialMode)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 12) {
                Picker("Mode", selection: $mode) {
                    ForEach(Mode.allCases) { item in
                        Text(item.rawValue).tag(item)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)

                if mode == .scan {
                    ScannerLookupView { product in
                        onSelect(product)
                        dismiss()
                    }
                } else {
                    SearchLookupView { product in
                        onSelect(product)
                        dismiss()
                    }
                }
            }
            .navigationTitle("Ajouter un aliment")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Fermer") { dismiss() }
                }
            }
        }
        .liquidGlassPage()
    }
}

private struct ScannerLookupView: View {
    @EnvironmentObject private var env: AppEnvironment

    let onSelect: (OFFProduct) -> Void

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
                    OFFProductSelectCard(product: product, onSelect: { onSelect(product) })
                } else {
                    Text("Scanne un code-barres pour choisir un produit.")
                        .foregroundColor(.secondary)
                }
            }
            .padding()
        }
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

private struct SearchLookupView: View {
    @EnvironmentObject private var env: AppEnvironment

    let onSelect: (OFFProduct) -> Void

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
                Button {
                    onSelect(product)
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
        .scrollContentBackground(.hidden)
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

private struct OFFProductSelectCard: View {
    let product: OFFProduct
    let onSelect: () -> Void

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

            Button("Choisir ce produit") {
                onSelect()
            }
            .buttonStyle(.borderedProminent)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .liquidGlassCard(cornerRadius: 16)
    }
}

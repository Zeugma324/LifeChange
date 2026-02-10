import SwiftUI
import CoreData

struct FridgeListView: View {
    @Environment(\.managedObjectContext) private var context
    @EnvironmentObject private var env: AppEnvironment
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \FoodItem.updatedAt, ascending: false)],
        predicate: NSPredicate(format: "isInFridge == YES")
    ) private var items: FetchedResults<FoodItem>

    @State private var searchText = ""
    @State private var showingAddOptions = false
    @State private var showingLookup = false
    @State private var lookupMode: FoodLookupView.Mode = .scan

    var body: some View {
        VStack(spacing: 12) {
            PageHeader(title: "Frigo") {
                Button {
                    showingAddOptions = true
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 16, weight: .semibold))
                }
            }

            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(.secondary)
                TextField("Rechercher", text: $searchText)
                    .textInputAutocapitalization(.sentences)
                    .disableAutocorrection(true)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(GlassStroke(cornerRadius: 14))
            .padding(.horizontal, 16)

            List {
                ForEach(filteredItems, id: \.objectID) { item in
                    NavigationLink {
                        FoodItemEditView(foodItem: item)
                            .environmentObject(env)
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
                        .padding(.vertical, 6)
                        .padding(.horizontal, 8)
                        .liquidGlassCard(cornerRadius: 14)
                    }
                    .swipeActions(edge: .trailing) {
                        Button(role: .destructive) {
                            deleteItem(item)
                            try? context.save()
                        } label: {
                            Label("Supprimer", systemImage: "trash")
                        }
                    }
                    .listRowBackground(Color.clear)
                }
            }
            .scrollContentBackground(.hidden)
            .liquidGlassPage()
        }
        .confirmationDialog("Ajouter au frigo", isPresented: $showingAddOptions) {
            Button("Scanner un code-barres") {
                lookupMode = .scan
                showingLookup = true
                showingAddOptions = false
            }
            Button("Rechercher (OpenFoodFacts)") {
                lookupMode = .search
                showingLookup = true
                showingAddOptions = false
            }
            Button("Annuler", role: .cancel) {}
        }
        .sheet(isPresented: $showingLookup) {
            FoodLookupView(initialMode: lookupMode) { product in
                let item = FoodItemHelper.upsert(from: product, context: context, setInFridge: true)
                item.isInFridge = true
                try? context.save()
                showingLookup = false
            }
            .environmentObject(env)
        }
        .safeAreaInset(edge: .bottom) {
            Color.clear.frame(height: AppConstants.tabBarInset + AppConstants.scrollBottomBuffer)
        }
    }

    private var filteredItems: [FoodItem] {
        if searchText.isEmpty { return Array(items) }
        return items.filter { item in
            item.name.localizedCaseInsensitiveContains(searchText) ||
            (item.brand?.localizedCaseInsensitiveContains(searchText) ?? false)
        }
    }

    private func deleteItem(_ item: FoodItem) {
        item.isInFridge = false
        item.updatedAt = Date()
    }
}

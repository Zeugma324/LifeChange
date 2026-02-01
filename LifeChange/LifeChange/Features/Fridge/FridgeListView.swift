import SwiftUI
import CoreData

struct FridgeListView: View {
    @Environment(\.managedObjectContext) private var context
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \FoodItem.updatedAt, ascending: false)],
        predicate: NSPredicate(format: "isInFridge == YES")
    ) private var items: FetchedResults<FoodItem>

    @State private var searchText = ""

    var body: some View {
        NavigationView {
            List {
                ForEach(filteredItems, id: \.objectID) { item in
                    NavigationLink {
                        FoodItemDetailView(foodItem: item)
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
                    }
                }
                .onDelete(perform: deleteItems)
            }
            .searchable(text: $searchText)
            .navigationTitle("Frigo")
        }
    }

    private var filteredItems: [FoodItem] {
        if searchText.isEmpty { return Array(items) }
        return items.filter { item in
            item.name.localizedCaseInsensitiveContains(searchText) ||
            (item.brand?.localizedCaseInsensitiveContains(searchText) ?? false)
        }
    }

    private func deleteItems(offsets: IndexSet) {
        for index in offsets {
            let item = filteredItems[index]
            item.isInFridge = false
            item.updatedAt = Date()
        }
        try? context.save()
    }
}

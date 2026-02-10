import SwiftUI
import CoreData

struct FridgePickerView: View {
    @Environment(\.managedObjectContext) private var context
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \FoodItem.updatedAt, ascending: false)],
        predicate: NSPredicate(format: "isInFridge == YES")
    ) private var items: FetchedResults<FoodItem>

    @Environment(\.dismiss) private var dismiss
    var onSelect: (FoodItem) -> Void

    @State private var searchText = ""

    var body: some View {
        NavigationStack {
            List {
                ForEach(filteredItems, id: \.objectID) { item in
                    Button {
                        onSelect(item)
                        dismiss()
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(item.name)
                            if let brand = item.brand, !brand.isEmpty {
                                Text(brand)
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                    }
                }
            }
            .searchable(text: $searchText)
            .navigationTitle("Sélection Frigo")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Fermer") { dismiss() }
                }
            }
        }
    }

    private var filteredItems: [FoodItem] {
        if searchText.isEmpty { return Array(items) }
        return items.filter { item in
            item.name.localizedCaseInsensitiveContains(searchText) ||
            (item.brand?.localizedCaseInsensitiveContains(searchText) ?? false)
        }
    }
}

import SwiftUI
import CoreData

struct CategoryPickerView: View {
    @Environment(\.managedObjectContext) private var context
    @FetchRequest(sortDescriptors: [NSSortDescriptor(keyPath: \Category.sortOrder, ascending: true)])
    private var categories: FetchedResults<Category>

    @Binding var selectedIDs: Set<NSManagedObjectID>
    @State private var newCategoryName = ""

    var body: some View {
        List {
            Section(header: Text("Catégories")) {
                ForEach(categories, id: \.objectID) { category in
                    Button {
                        toggle(category)
                    } label: {
                        HStack {
                            Text(category.name)
                            Spacer()
                            if selectedIDs.contains(category.objectID) {
                                Image(systemName: "checkmark")
                                    .foregroundColor(.accentColor)
                            }
                        }
                    }
                }
            }

            Section(header: Text("Nouvelle catégorie")) {
                HStack {
                    TextField("Nom", text: $newCategoryName)
                    Button("Ajouter") {
                        addCategory()
                    }
                    .disabled(newCategoryName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
        .navigationTitle("Catégories")
    }

    private func toggle(_ category: Category) {
        if selectedIDs.contains(category.objectID) {
            selectedIDs.remove(category.objectID)
        } else {
            selectedIDs.insert(category.objectID)
        }
    }

    private func addCategory() {
        let category = Category(context: context)
        category.id = UUID()
        category.name = newCategoryName.trimmingCharacters(in: .whitespacesAndNewlines)
        category.sortOrder = Int32(categories.count)
        category.colorHex = nil
        newCategoryName = ""
        try? context.save()
    }
}

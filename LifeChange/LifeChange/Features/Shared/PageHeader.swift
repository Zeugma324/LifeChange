import SwiftUI

struct PageHeader<Actions: View>: View {
    let title: String
    @ViewBuilder var actions: Actions

    init(title: String, @ViewBuilder actions: () -> Actions) {
        self.title = title
        self.actions = actions()
    }

    var body: some View {
        HStack {
            Text(title)
                .font(.system(.headline, design: .rounded))
                .fontWeight(.semibold)

            Spacer()

            actions
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(GlassStroke(cornerRadius: 16))
        .padding(.horizontal, 16)
        .padding(.top, 6)
    }
}

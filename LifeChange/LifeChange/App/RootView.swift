import SwiftUI

struct RootView: View {
    @EnvironmentObject private var env: AppEnvironment
    @Environment(\.managedObjectContext) private var context
    @State private var mealResetID = UUID()

    var body: some View {
        NavigationStack {
            ZStack {
                LiquidGlassBackground()

                PagedTabView(selection: $env.selectedTab, tabs: AppTab.allCases) { tab in
                    switch tab {
                    case .today:
                        return AnyView(
                            TodayView()
                                .environmentObject(env)
                                .environment(\.managedObjectContext, context)
                        )
                    case .meal:
                        return AnyView(
                            MealCaptureView()
                                .id(mealResetID)
                                .environmentObject(env)
                                .environment(\.managedObjectContext, context)
                        )
                    case .fridge:
                        return AnyView(
                            FridgeListView()
                                .environmentObject(env)
                                .environment(\.managedObjectContext, context)
                        )
                    case .stats:
                        return AnyView(
                            StatsView()
                                .environmentObject(env)
                                .environment(\.managedObjectContext, context)
                        )
                    }
                }
            }
            .overlay(alignment: .bottom) {
                CustomTabBar(selectedTab: $env.selectedTab)
                    .padding(.bottom, 8)
            }
            .onChange(of: env.selectedTab) { oldValue, newValue in
                if oldValue == .meal, newValue != .meal {
                    mealResetID = UUID()
                }
            }
        }
    }
}

private struct CustomTabBar: View {
    @Binding var selectedTab: AppTab

    private let items: [(tab: AppTab, label: String, icon: String)] = [
        (.today, "Aujourd'hui", "calendar"),
        (.meal, "Plat", "camera"),
        (.fridge, "Frigo", "tray.full"),
        (.stats, "Stats", "chart.bar")
    ]

    var body: some View {
        HStack(spacing: 12) {
            ForEach(items, id: \.tab) { item in
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        selectedTab = item.tab
                    }
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: item.icon)
                            .font(.system(size: 16, weight: .semibold))
                        Text(item.label)
                            .font(.caption2)
                    }
                    .foregroundColor(selectedTab == item.tab ? Color.primary : Color.secondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(selectedTab == item.tab ? Color.primary.opacity(0.08) : Color.clear)
                    )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(GlassStroke(cornerRadius: 22))
        .padding(.horizontal, 16)
        .padding(.top, 6)
        .padding(.bottom, 6)
    }
}

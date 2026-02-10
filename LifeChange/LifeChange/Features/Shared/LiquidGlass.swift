import SwiftUI

struct LiquidGlassBackground: View {
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        ZStack {
            LinearGradient(
                colors: colorScheme == .dark
                ? [
                    Color(red: 0.05, green: 0.07, blue: 0.10),
                    Color(red: 0.10, green: 0.14, blue: 0.22),
                    Color(red: 0.08, green: 0.10, blue: 0.14)
                ]
                : [
                    Color(red: 0.92, green: 0.96, blue: 1.0),
                    Color(red: 0.78, green: 0.88, blue: 1.0),
                    Color(red: 0.95, green: 0.98, blue: 0.97)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            Circle()
                .fill(colorScheme == .dark ? Color.white.opacity(0.08) : Color.white.opacity(0.35))
                .frame(width: 220, height: 220)
                .blur(radius: 24)
                .offset(x: -120, y: -180)

            Circle()
                .fill(colorScheme == .dark ? Color.blue.opacity(0.22) : Color.blue.opacity(0.18))
                .frame(width: 280, height: 280)
                .blur(radius: 36)
                .offset(x: 150, y: -80)

            RoundedRectangle(cornerRadius: 120, style: .continuous)
                .fill(colorScheme == .dark ? Color.white.opacity(0.06) : Color.white.opacity(0.18))
                .frame(width: 360, height: 220)
                .blur(radius: 40)
                .offset(x: 0, y: 220)
        }
        .ignoresSafeArea()
    }
}

struct GlassStroke: View {
    @Environment(\.colorScheme) private var colorScheme
    let cornerRadius: CGFloat

    var body: some View {
        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
            .stroke(colorScheme == .dark ? Color.white.opacity(0.12) : Color.white.opacity(0.25), lineWidth: 1)
    }
}

extension View {
    func liquidGlassCard(cornerRadius: CGFloat = 16) -> some View {
        modifier(LiquidGlassCardModifier(cornerRadius: cornerRadius))
    }

    func liquidGlassPage() -> some View {
        self
            .background(LiquidGlassBackground())
            .toolbarBackground(.ultraThinMaterial, for: .navigationBar)
    }

    func glassStroke(cornerRadius: CGFloat) -> some View {
        overlay(GlassStroke(cornerRadius: cornerRadius))
    }
}

private struct LiquidGlassCardModifier: ViewModifier {
    @Environment(\.colorScheme) private var colorScheme
    let cornerRadius: CGFloat

    func body(content: Content) -> some View {
        content
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .overlay(GlassStroke(cornerRadius: cornerRadius))
            .shadow(color: Color.black.opacity(colorScheme == .dark ? 0.35 : 0.08), radius: 12, x: 0, y: 8)
    }
}

import SwiftUI

// MARK: - Glass cage (Verity lives behind a real system glass pane)

struct GlassCage: View {
    @ObservedObject var model: PetModel
    var broken: Bool
    var onTap: () -> Void

    @State private var ripple: CGFloat = 0
    @State private var rippleOpacity: Double = 0
    @State private var tapPoint: CGPoint = .center

    var body: some View {
        GeometryReader { geo in
            let size = geo.size

            ZStack {
                // Interior: what you see *through* the glass
                ZStack {
                    RoundedRectangle(cornerRadius: 34, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color(red: 0.05, green: 0.03, blue: 0.10),
                                    Color(red: 0.10, green: 0.04, blue: 0.16)
                                ],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )

                    // Dust motes / cold air
                    ForEach(0..<14) { i in
                        Circle()
                            .fill(.white.opacity(0.10))
                            .frame(width: CGFloat(2 + (i % 3)))
                            .offset(
                                x: CGFloat((i * 37) % Int(size.width)) - size.width / 2,
                                y: CGFloat((i * 53) % Int(size.height)) - size.height / 2
                            )
                            .blur(radius: 0.4)
                    }

                    VerityPortrait(mood: model.mood, broken: broken)
                        .padding(18)
                        .blur(radius: 0.6).scaleEffect(model.mood == .angry ? 1.0 : 1.0)

                    // Reflection on the inner pane edge
                    RoundedRectangle(cornerRadius: 34, style: .continuous)
                        .strokeBorder(
                            LinearGradient(
                                colors: [.white.opacity(0.22), .clear, .white.opacity(0.10)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1
                        )
                }
                .clipShape(RoundedRectangle(cornerRadius: 34, style: .continuous))

                // The glass itself: real system liquid glass on iOS 26
                RoundedRectangle(cornerRadius: 34, style: .continuous)
                    .fill(.clear)
                    .glassPane()

                // Impact ripple
                Circle()
                    .strokeBorder(.white.opacity(0.6 * rippleOpacity), lineWidth: 2)
                    .frame(width: 90 * ripple, height: 90 * ripple)
                    .position(tapPoint)
                    .allowsHitTesting(false)

                // Rim highlight
                RoundedRectangle(cornerRadius: 34, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: [.white.opacity(0.38), .white.opacity(0.04), .white.opacity(0.18)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1.2
                    )
                    .allowsHitTesting(false)
            }
            .contentShape(RoundedRectangle(cornerRadius: 34, style: .continuous))
            .onTapGesture(coordinateSpace: .local) { location in
                tapPoint = location
                pulse()
                onTap()
            }
        }
        .frame(height: 320)
    }

    private func pulse() {
        ripple = 0.3
        rippleOpacity = 1
        withAnimation(.easeOut(duration: 0.6)) {
            ripple = 2.2
            rippleOpacity = 0
        }
    }
}

private struct GlassPane: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            content.glassEffect(.clear.tint(.white.opacity(0.04)).interactive(), in: .rect(cornerRadius: 34))
        } else {
            content.background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 34, style: .continuous))
        }
    }
}

extension View {
    func glassPane() -> some View { modifier(GlassPane()) }
}

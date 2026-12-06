import SwiftUI

// MARK: - Animated gradient background (port of the CSS "goo" gradient)

struct GooGradientBackground: View {
    var animated: Bool = true
    var opaqueBase: Bool = false
    @State private var run = false

    private static let bg1 = Color(red: 108 / 255, green: 0, blue: 162 / 255)
    private static let bg2 = Color(red: 0, green: 17 / 255, blue: 82 / 255)

    private static let c1 = Color(red: 18 / 255, green: 113 / 255, blue: 1)
    private static let c2 = Color(red: 221 / 255, green: 74 / 255, blue: 1)
    private static let c3 = Color(red: 100 / 255, green: 220 / 255, blue: 1)
    private static let c4 = Color(red: 200 / 255, green: 50 / 255, blue: 50 / 255)
    private static let c5 = Color(red: 180 / 255, green: 180 / 255, blue: 50 / 255)

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let d = max(w, h) * 0.8

            ZStack {
                LinearGradient(colors: [Self.bg1, Self.bg2], startPoint: .topLeading, endPoint: .bottomTrailing)
                    .opacity(opaqueBase ? 1 : 0)

                // g1 — vertical drift
                blob(color: Self.c1, diameter: d, opacity: 1)
                    .offset(y: run ? h * 0.35 : -h * 0.35)
                    .animation(.easeInOut(duration: 15).repeatForever(autoreverses: true), value: run)

                // g2 — orbit, reverse
                orbiting(color: Self.c2, diameter: d, radius: 190, opacity: 1, degrees: 360, duration: 20, reversed: true)

                // g3 — big slow orbit
                orbiting(color: Self.c3, diameter: d, radius: 260, opacity: 1, degrees: 360, duration: 40, reversed: false, dx: -120, dy: 100)

                // g4 — horizontal drift
                blob(color: Self.c4, diameter: d, opacity: 0.7)
                    .offset(x: run ? w * 0.35 : -w * 0.35)
                    .animation(.easeInOut(duration: 20).repeatForever(autoreverses: true), value: run)

                // g5 — huge fast orbit
                orbiting(color: Self.c5, diameter: d * 1.7, radius: 330, opacity: 1, degrees: 360, duration: 22, reversed: false, dy: -60)
            }
            .saturation(1.08)
        }
        .ignoresSafeArea()
        .onAppear { if animated { run = true } }
    }

    private func blob(color: Color, diameter: CGFloat, opacity: Double) -> some View {
        Circle()
            .fill(
                RadialGradient(
                    colors: [color.opacity(0.85), color.opacity(0.25), color.opacity(0)],
                    center: .center,
                    startRadius: 0,
                    endRadius: diameter / 2
                )
            )
            .frame(width: diameter, height: diameter)
            .blendMode(.hardLight)
            .opacity(opacity)
    }

    private func orbiting(color: Color, diameter: CGFloat, radius: CGFloat, opacity: Double,
                          degrees: Double, duration: Double, reversed: Bool,
                          dx: CGFloat = 0, dy: CGFloat = 0) -> some View {
        ZStack {
            blob(color: color, diameter: diameter, opacity: opacity)
                .offset(x: dx, y: dy)
                .offset(x: radius)
        }
        .rotationEffect(.degrees(run ? (reversed ? -degrees : degrees) : 0))
        .animation(.linear(duration: duration).repeatForever(autoreverses: false), value: run)
    }
}

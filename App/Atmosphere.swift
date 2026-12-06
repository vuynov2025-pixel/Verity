import SwiftUI

// MARK: - Atmosphere

struct LampCeiling: View {
    var broken: Bool
    var night: Bool

    @State private var flicker = 1.0
    @State private var shards: [Shard] = []
    @State private var timer: Timer?

    private struct Shard: Identifiable {
        let id = UUID()
        var x: CGFloat
        var y: CGFloat
        var rotation: Double
        var fall: CGFloat
        var opacity: Double
    }

    private var lit: Bool { !broken && !night }

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .top) {
                Rectangle()
                    .fill(.white.opacity(0.12))
                    .frame(width: 1, height: 26)
                    .frame(maxWidth: .infinity, alignment: .trailing)
                    .padding(.trailing, geo.size.width * 0.26)
                    .padding(.top, 20)

                Rectangle()
                    .fill(.white.opacity(0.12))
                    .frame(width: 1, height: 18)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.leading, geo.size.width * 0.2)
                    .padding(.top, 20)

                if broken {
                    Circle()
                        .fill(.white.opacity(0.06))
                        .frame(width: 14, height: 14)
                        .offset(x: -geo.size.width * 0.26, y: 26)
                } else {
                    Circle()
                        .fill(.yellow.opacity(0.85 * flicker))
                        .frame(width: 16, height: 16)
                        .blur(radius: 0.6)
                        .shadow(color: .yellow.opacity(0.75 * flicker), radius: 26)
                        .offset(x: geo.size.width * 0.2, y: 26)
                        .opacity(night ? 0.3 : 1)
                }

                if lit {
                    Triangle()
                        .fill(
                            LinearGradient(
                                colors: [.yellow.opacity(0.14 * flicker), .clear],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .frame(width: geo.size.width * 0.9, height: geo.size.height * 1.6)
                        .offset(x: geo.size.width * 0.2, y: 26)
                        .blur(radius: 14)
                        .allowsHitTesting(false)
                }

                ForEach(shards) { shard in
                    Image(systemName: "triangle.fill")
                        .font(.system(size: 7))
                        .foregroundStyle(.white.opacity(0.55 * shard.opacity))
                        .rotationEffect(.degrees(shard.rotation))
                        .offset(x: shard.x, y: shard.y + shard.fall)
                }
            }
            .frame(height: geo.size.height, alignment: .top)
            .onAppear { startFlicker() }
            .onDisappear {
                timer?.invalidate()
                timer = nil
            }
            .onChange(of: broken) { isBroken in
                if isBroken { shatter(in: geo.size) }
            }
        }
        .allowsHitTesting(false)
    }

    private func startFlicker() {
        guard timer == nil else { return }
        timer = Timer.scheduledTimer(withTimeInterval: 0.18, repeats: true) { _ in
            if broken || night {
                flicker = 0
                return
            }
            let value = Bool.random() ? 1.0 : Double.random(in: 0.45...0.9)
            withAnimation(.linear(duration: 0.08)) { flicker = value }
        }
    }

    private func shatter(in size: CGSize) {
        var generated: [Shard] = []
        for _ in 0..<22 {
            generated.append(Shard(
                x: CGFloat.random(in: -size.width * 0.22...size.width * 0.22),
                y: 26,
                rotation: Double.random(in: 0...360),
                fall: 0,
                opacity: 1
            ))
        }
        shards = generated
        withAnimation(.easeIn(duration: 0.85)) {
            for index in shards.indices {
                shards[index].fall = size.height * CGFloat.random(in: 0.25...0.5)
                shards[index].opacity = 0
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
            shards = []
        }
    }
}

struct Triangle: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.midX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

struct AtmoBackdrop: View {
    var broken: Bool
    var night: Bool

    var body: some View {
        ZStack {
            // Static base gradient: always visible, guaranteed colour.
            LinearGradient(
                colors: broken
                    ? [Color(red: 0.32, green: 0.06, blue: 0.12), Color(red: 0.10, green: 0.02, blue: 0.06)]
                    : [Color(red: 0.42, green: 0.05, blue: 0.62), Color(red: 0.03, green: 0.10, blue: 0.42)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            // Animated colour blobs. They start their animation only after the
            // first frame, so the base gradient is what you see immediately.
            GooGradientBackground()
                .blendMode(.plusLighter)
                .opacity(broken ? 0.55 : 1.0)
                .saturation(broken ? 0.5 : 1.0)

            if broken {
                LinearGradient(
                    colors: [.red.opacity(0.20), .clear, .black.opacity(0.35)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }

            if night {
                Color.black.opacity(0.35)
            }

            NoiseOverlay()
                .opacity(0.10)
        }
        .ignoresSafeArea()
    }
}

struct NoiseOverlay: View {
    var body: some View {
        Canvas { context, size in
            var generator = SystemRandomNumberGenerator()
            for _ in 0..<260 {
                let x = CGFloat(Double.random(in: 0...1, using: &generator)) * size.width
                let y = CGFloat(Double.random(in: 0...1, using: &generator)) * size.height
                let alpha = Double.random(in: 0.02...0.08, using: &generator)
                context.fill(
                    Path(ellipseIn: CGRect(x: x, y: y, width: 1.4, height: 1.4)),
                    with: .color(.white.opacity(alpha))
                )
            }
        }
        .allowsHitTesting(false)
    }
}
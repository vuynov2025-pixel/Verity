import SwiftUI

// MARK: - Pages

enum PetTab: Int, CaseIterable, Identifiable {
    case pet
    case care
    case stats
    case settings

    var id: Int { rawValue }

    var title: String {
        switch self {
        case .pet: return "Верность"
        case .care: return "Уход"
        case .stats: return "Статистика"
        case .settings: return "Настройки"
        }
    }

    var icon: String {
        switch self {
        case .pet: return "heart.circle.fill"
        case .care: return "fork.knife"
        case .stats: return "chart.line.uptrend.xyaxis"
        case .settings: return "gearshape.fill"
        }
    }
}

// MARK: - Draggable glass tab bar

struct SystemGlassTabBar: View {
    @Binding var tab: PetTab
    var badge: Int = 0
    var onDragChanged: (Bool) -> Void = { _ in }

    @State private var progress: CGFloat = 0
    @State private var dragging = false
    @State private var started = false

    private let barHeight: CGFloat = 74

    var body: some View {
        GeometryReader { geo in
            let count = CGFloat(PetTab.allCases.count)
            let itemWidth = geo.size.width / count
            let indicatorWidth = itemWidth - 6

            ZStack(alignment: .leading) {
                // Backing glass
                Capsule(style: .continuous)
                    .fill(.clear)
                    .modifier(BarGlass())
                    .overlay {
                        Capsule(style: .continuous)
                            .strokeBorder(
                                LinearGradient(
                                    colors: [.white.opacity(0.28), .white.opacity(0.04)],
                                    startPoint: .top,
                                    endPoint: .bottom
                                ),
                                lineWidth: 0.7
                            )
                    }

                // Moving lens
                Capsule(style: .continuous)
                    .fill(.clear)
                    .modifier(LensGlass())
                    .overlay {
                        Capsule(style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [.white.opacity(0.22), .white.opacity(0.04), .black.opacity(0.12)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                    }
                    .overlay(alignment: .topLeading) {
                        Capsule(style: .continuous)
                            .fill(
                                RadialGradient(
                                    colors: [.white.opacity(0.55), .clear],
                                    center: .init(x: 0.3, y: 0.1),
                                    startRadius: 0,
                                    endRadius: 46
                                )
                            )
                            .blur(radius: 2)
                    }
                    .overlay {
                        Capsule(style: .continuous)
                            .strokeBorder(.white.opacity(0.35), lineWidth: 0.8)
                    }
                    .frame(width: indicatorWidth, height: barHeight - 12)
                    .shadow(color: .black.opacity(0.35), radius: 10, y: 5)
                    .offset(x: 3 + progress * itemWidth)
                    .allowsHitTesting(false)

                // Items
                HStack(spacing: 0) {
                    ForEach(PetTab.allCases) { item in
                        let index = CGFloat(item.rawValue)
                        let closeness = max(0, 1 - abs(progress - index))
                        VStack(spacing: 3) {
                            ZStack(alignment: .topTrailing) {
                                Image(systemName: item.icon)
                                    .font(.system(size: 17 + 2 * closeness, weight: .semibold))
                                    .shadow(color: .white.opacity(0.35 * closeness), radius: 6)
                                if item == .care, badge > 0 {
                                    Text("\(badge)")
                                        .font(.system(size: 9, weight: .bold, design: .rounded))
                                        .foregroundStyle(.white)
                                        .padding(.horizontal, 4)
                                        .padding(.vertical, 1)
                                        .background(Capsule().fill(.red))
                                        .offset(x: 8, y: -6)
                                }
                            }
                            Text(item.title)
                                .font(.system(size: 9.5, weight: closeness > 0.5 ? .bold : .medium))
                                .lineLimit(1)
                                .minimumScaleFactor(0.7)
                        }
                        .foregroundStyle(.white.opacity(0.42 + 0.58 * closeness))
                        .frame(width: itemWidth, height: barHeight)
                        .contentShape(Rectangle())
                        .onTapGesture {
                            jump(to: item)
                        }
                    }
                }
            }
            .frame(height: barHeight)
            .contentShape(Capsule(style: .continuous))
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        if !dragging {
                            dragging = true
                            started = true
                            onDragChanged(true)
                        }
                        let raw = (value.location.x - 3 - indicatorWidth / 2) / itemWidth
                        let clamped = min(max(raw, 0), count - 1)

                        var transaction = Transaction()
                        transaction.disablesAnimations = true
                        withTransaction(transaction) {
                            progress = clamped
                        }
                        syncSelection()
                    }
                    .onEnded { _ in
                        dragging = false
                        onDragChanged(false)
                        snap()
                    }
            )
        }
        .frame(height: barHeight)
        .onAppear {
            progress = CGFloat(tab.rawValue)
        }
        .onChange(of: tab) { newValue in
            guard !dragging else { return }
            withAnimation(.spring(response: 0.42, dampingFraction: 0.82)) {
                progress = CGFloat(newValue.rawValue)
            }
        }
    }

    private func syncSelection() {
        let index = Int((progress).rounded())
        guard index >= 0, index < PetTab.allCases.count else { return }
        let target = PetTab.allCases[index]
        if target != tab {
            Haptics.soft()
            tab = target
        }
    }

    private func snap() {
        let index = Int(progress.rounded())
        let target = PetTab.allCases[min(max(index, 0), PetTab.allCases.count - 1)]
        withAnimation(.spring(response: 0.34, dampingFraction: 0.78)) {
            progress = CGFloat(target.rawValue)
        }
        if target != tab {
            Haptics.tap()
            tab = target
        }
    }

    private func jump(to item: PetTab) {
        Haptics.soft()
        withAnimation(.spring(response: 0.36, dampingFraction: 0.8)) {
            progress = CGFloat(item.rawValue)
        }
        if tab != item {
            tab = item
        }
    }
}

// MARK: - Glass modifiers

private struct BarGlass: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            content.glassEffect(.regular, in: .capsule)
        } else {
            content.background(.ultraThinMaterial, in: Capsule(style: .continuous))
        }
    }
}

private struct LensGlass: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            content.glassEffect(.regular.tint(.white.opacity(0.08)).interactive(), in: .capsule)
        } else {
            content.background(.ultraThinMaterial, in: Capsule(style: .continuous))
        }
    }
}

// MARK: - Root

struct PetRootView: View {
    @StateObject private var model = PetModel()
    @StateObject private var dread = Dread.shared
    @StateObject private var scare = ScareController()
    @State private var tab: PetTab = .pet
    @State private var isDragging = false

    var body: some View {
        ZStack {
            AtmoBackdrop(broken: dread.lampsBroken, night: dread.nightMode)

            Group {
                switch tab {
                case .pet: PetHomeView(model: model, scare: scare)
                case .care: CareView(model: model)
                case .stats: StatsView(model: model)
                case .settings: SettingsView(model: model)
                }
            }
            .id(tab)
            .transition(
                .asymmetric(
                    insertion: .opacity.combined(with: .scale(scale: isDragging ? 1 : 0.98)),
                    removal: .opacity
                )
            )
            .animation(.easeOut(duration: 0.18), value: tab)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                SystemGlassTabBar(tab: $tab, badge: model.needsAttention ? 1 : 0) { dragging in
                    isDragging = dragging
                }
                .padding(.horizontal, 16)
                .padding(.top, 6)
                .padding(.bottom, 4)
            }

            ScareOverlay(controller: scare, model: model)
        }
        .preferredColorScheme(.dark)
        .onAppear {
            model.startTicking()
            Dread.shared.preloadJumpscare()
        }
        .onChange(of: model.mood) { mood in
            if mood == .angry { triggerScare() }
        }
    }

    private func triggerScare() {
        guard scare.stage == .idle else { return }
        withAnimation(.easeOut(duration: 0.25)) {
            scare.start()
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.55) {
            scare.beginZoom()
        }
        model.markAngerSeen()
    }
}

// MARK: - Scare overlay

struct ScareOverlay: View {
    @ObservedObject var controller: ScareController
    @ObservedObject var model: PetModel

    var body: some View {
        if controller.stage != .idle {
            ZStack {
                Color.black.opacity(0.97).ignoresSafeArea()

                GeometryReader { geo in
                    let zoom = 1 + controller.zoomTarget * 1.9
                    VerityPortrait(mood: .angry, broken: true, scale: zoom)
                        .frame(width: geo.size.width, height: geo.size.height)
                        .offset(x: CGFloat.random(in: -8...8), y: CGFloat.random(in: -8...8))
                        .animation(.easeInOut(duration: 5.0), value: controller.zoomTarget)
                }

                VStack {
                    Spacer()
                    Text("не трогай")
                        .font(.system(size: 13, weight: .bold))
                        .kerning(6)
                        .foregroundStyle(.red.opacity(0.75))
                        .padding(.bottom, 40)
                }
                .allowsHitTesting(false)
            }
            .ignoresSafeArea()
            .transition(.opacity)
            .zIndex(10)
        }
    }
}

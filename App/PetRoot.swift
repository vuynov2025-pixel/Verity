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

// MARK: - Slide-in page

struct PageShell<Content: View>: View {
    var isActive: Bool
    var direction: CGFloat
    @ViewBuilder var content: Content

    @State private var offset: CGFloat = 0
    @State private var opacity: Double = 1

    var body: some View {
        content
            .offset(x: offset)
            .opacity(opacity)
            .onChange(of: isActive) { active in
                guard active else { return }
                var transaction = Transaction()
                transaction.disablesAnimations = true
                withTransaction(transaction) {
                    offset = direction * 110
                    opacity = 0.15
                }
                withAnimation(.spring(response: 0.38, dampingFraction: 0.86)) {
                    offset = 0
                    opacity = 1
                }
            }
    }
}

// MARK: - Root

struct PetRootView: View {
    @StateObject private var model = PetModel()
    @StateObject private var dread = Dread.shared
    @StateObject private var scare = ScareController()

    @State private var tab: PetTab = .pet
    @State private var direction: CGFloat = 1

    private var selection: Binding<PetTab> {
        Binding(
            get: { tab },
            set: { newValue in
                guard newValue != tab else { return }
                direction = newValue.rawValue > tab.rawValue ? 1 : -1
                tab = newValue
            }
        )
    }

    var body: some View {
        ZStack {
            AtmoBackdrop(broken: dread.lampsBroken, night: dread.nightMode)

            TabView(selection: selection) {
                PageShell(isActive: tab == .pet, direction: direction) {
                    PetHomeView(model: model, scare: scare)
                }
                .tag(PetTab.pet)
                .tabItem { Label("Верность", systemImage: "heart.circle.fill") }

                PageShell(isActive: tab == .care, direction: direction) {
                    CareView(model: model)
                }
                .tag(PetTab.care)
                .tabItem { Label("Уход", systemImage: "fork.knife") }
                .badge(model.needsAttention ? 1 : 0)

                PageShell(isActive: tab == .stats, direction: direction) {
                    StatsView(model: model)
                }
                .tag(PetTab.stats)
                .tabItem { Label("Статистика", systemImage: "chart.line.uptrend.xyaxis") }

                PageShell(isActive: tab == .settings, direction: direction) {
                    SettingsView(model: model)
                }
                .tag(PetTab.settings)
                .tabItem { Label("Настройки", systemImage: "gearshape.fill") }
            }
            .background(Color.clear)
            .tint(.white)

            ScareOverlay(controller: scare, model: model)
        }
        .preferredColorScheme(.dark)
        .onAppear {
            model.startTicking()
            Dread.shared.preloadJumpscare()
            applyTabBarAppearance()
        }
        .onChange(of: model.mood) { mood in
            if mood == .angry { triggerScare() }
        }
    }

    private func applyTabBarAppearance() {
        let transparent = UITabBarAppearance()
        transparent.configureWithTransparentBackground()
        transparent.backgroundEffect = nil
        transparent.backgroundColor = .clear
        UITabBar.appearance().standardAppearance = transparent
        UITabBar.appearance().scrollEdgeAppearance = transparent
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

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

// MARK: - Root

struct PetRootView: View {
    @StateObject private var model = PetModel()
    @StateObject private var dread = Dread.shared
    @StateObject private var scare = ScareController()
    @State private var tab: PetTab = .pet

    var body: some View {
        ZStack {
            AtmoBackdrop(broken: dread.lampsBroken, night: dread.nightMode)

            TabView(selection: $tab) {
                PetHomeView(model: model, scare: scare)
                    .tag(PetTab.pet)
                    .tabItem { Label("Верность", systemImage: "heart.circle.fill") }

                CareView(model: model)
                    .tag(PetTab.care)
                    .tabItem { Label("Уход", systemImage: "fork.knife") }
                    .badge(model.needsAttention ? 1 : 0)

                StatsView(model: model)
                    .tag(PetTab.stats)
                    .tabItem { Label("Статистика", systemImage: "chart.line.uptrend.xyaxis") }

                SettingsView(model: model)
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
            let appearance = UITabBarAppearance()
            appearance.configureWithDefaultBackground()
            UITabBar.appearance().standardAppearance = appearance
            UITabBar.appearance().scrollEdgeAppearance = appearance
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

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

struct SystemGlassTabBar: View {
    @Binding var tab: PetTab
    var badge: Int = 0

    var body: some View {
        if #available(iOS 26.0, *) {
            nativeBar
        } else {
            legacyBar
        }
    }

    @available(iOS 26.0, *)
    private var nativeBar: some View {
        HStack(spacing: 4) {
            ForEach(PetTab.allCases) { item in
                tabButton(item)
            }
        }
        .padding(5)
        .glassEffect(.regular.interactive(), in: .capsule)
    }

    private var legacyBar: some View {
        HStack(spacing: 4) {
            ForEach(PetTab.allCases) { item in
                tabButton(item)
            }
        }
        .padding(5)
        .glassSurface(cornerRadius: 30, tint: .white.opacity(0.06))
    }

    private func tabButton(_ item: PetTab) -> some View {
        Button {
            guard tab != item else { return }
            Haptics.soft()
            withAnimation(.spring(response: 0.4, dampingFraction: 0.82)) {
                tab = item
            }
        } label: {
            VStack(spacing: 3) {
                Image(systemName: item.icon)
                    .font(.system(size: 18, weight: .semibold))
                Text(item.title)
                    .font(.system(size: 10, weight: .semibold))
            }
            .foregroundStyle(tab == item ? Color.white : Color.white.opacity(0.6))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 9)
            .background {
                if tab == item {
                    Capsule(style: .continuous)
                        .fill(.white.opacity(0.14))
                        .overlay {
                            Capsule(style: .continuous)
                                .strokeBorder(.white.opacity(0.2), lineWidth: 0.6)
                        }
                }
            }
            .overlay(alignment: .topTrailing) {
                if item == .care, badge > 0 {
                    Text("\(badge)")
                        .font(.system(size: 9, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 4)
                        .padding(.vertical, 1)
                        .background(Capsule().fill(.red))
                        .padding(.trailing, 14)
                        .padding(.top, 4)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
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

            Group {
                switch tab {
                case .pet: PetHomeView(model: model, scare: scare)
                case .care: CareView(model: model)
                case .stats: StatsView(model: model)
                case .settings: SettingsView(model: model)
                }
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                SystemGlassTabBar(tab: $tab, badge: model.needsAttention ? 1 : 0)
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

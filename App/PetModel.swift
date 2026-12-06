import SwiftUI

// MARK: - Pet model

enum PetMood: String, CaseIterable {
    case happy, calm, hungry, sleepy, sad, excited, angry

    var label: String {
        switch self {
        case .happy: return "Счастлив"
        case .calm: return "Спокоен"
        case .hungry: return "Голоден"
        case .sleepy: return "Сонный"
        case .sad: return "Грустит"
        case .excited: return "В восторге"
        case .angry: return "Зол"
        }
    }
}

@MainActor
final class PetModel: ObservableObject {
    @AppStorage("verity.name") var name: String = "Verity"
    @AppStorage("verity.born") var born: Double = 0
    @AppStorage("verity.lastAnger") var lastAnger: Double = 0

    @Published var satiety: Double = 0.6
    @Published var energy: Double = 0.7
    @Published var joy: Double = 0.75
    @Published var trust: Double = 0.5
    @Published var sleeping: Bool = false
    @Published var lastAction: String = "Верность ждёт вас"
    @Published var heartBeat: Int = 0
    @Published var history: [Double] = []
    @Published var anger: Double = 0

    private var ticker: Timer?

    var mood: PetMood {
        if anger > 0.9 { return .angry }
        if sleeping { return .sleepy }
        if satiety < 0.25 { return .hungry }
        if energy < 0.2 { return .sleepy }
        if joy > 0.9 { return .excited }
        if joy < 0.3 { return .sad }
        if satiety > 0.7 && joy > 0.6 { return .happy }
        return .calm
    }

    var needsAttention: Bool {
        satiety < 0.3 || energy < 0.25 || joy < 0.3
    }

    var ageDays: Int {
        guard born > 0 else { return 0 }
        return max(0, Int(Date().timeIntervalSince1970 - born) / 86_400)
    }

    var levelTitle: String {
        let score = (satiety + energy + joy + trust) / 4
        switch score {
        case 0.85...: return "Светится"
        case 0.65..<0.85: return "В форме"
        case 0.45..<0.65: return "Средне"
        case 0.25..<0.45: return "Нужен уход"
        default: return "Всё плохо"
        }
    }

    func startTicking() {
        if born == 0 { born = Date().timeIntervalSince1970 }
        if history.isEmpty { history = Array(repeating: 0.5, count: 24) }
        guard ticker == nil else { return }
        ticker = Timer.scheduledTimer(withTimeInterval: 12, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.tick() }
        }
    }

    private func tick() {
        guard !sleeping else {
            energy = min(1, energy + 0.02)
            return
        }
        satiety = max(0, satiety - 0.005)
        energy = max(0, energy - 0.004)
        joy = max(0, joy - 0.003)
        anger = max(0, anger - 0.02)

        if satiety < 0.2 || joy < 0.2 {
            anger = min(1, anger + 0.06)
        }
        if anger > 0.9 {
            lastAction = "Не трогай. Правда."
        }

        heartBeat += 1
        if heartBeat % 25 == 0 {
            history.removeFirst()
            history.append((satiety + energy + joy) / 3)
        }
    }

    func feed() {
        satiety = min(1, satiety + 0.22)
        joy = min(1, joy + 0.05)
        anger = max(0, anger - 0.2)
        lastAction = "\(name) проглотил еду не жуя"
        Haptics.success()
    }

    func play() {
        joy = min(1, joy + 0.2)
        energy = max(0, energy - 0.08)
        trust = min(1, trust + 0.02)
        anger = max(0, anger - 0.1)
        lastAction = "Вы поиграли с \(name)"
        Haptics.tap()
    }

    func pet() {
        joy = min(1, joy + 0.1)
        trust = min(1, trust + 0.04)
        lastAction = "\(name) следит за вашей рукой"
        Haptics.soft()
    }

    func disturb() {
        anger = min(1, anger + 0.45)
        joy = max(0, joy - 0.1)
        lastAction = anger > 0.9 ? "Не трогай. Правда." : "\(name) недоволен"
        Haptics.rigid()
    }

    func toggleSleep() {
        sleeping.toggle()
        lastAction = sleeping ? "\(name) уснул" : "\(name) проснулся"
        Haptics.rigid()
    }

    func reset() {
        satiety = 0.6
        energy = 0.7
        joy = 0.75
        trust = 0.5
        anger = 0
        sleeping = false
        history = Array(repeating: 0.5, count: 24)
        lastAction = "Всё началось заново"
        lastAnger = 0
        Dread.shared.resetEverything()
        UserDefaults.standard.set(false, forKey: "verity.crashed")
    }

    func markAngerSeen() {
        lastAnger = Date().timeIntervalSince1970
    }
}

// MARK: - Verity portrait

struct VerityPortrait: View {
    var mood: PetMood
    var broken: Bool
    var scale: CGFloat = 1

    private var imageName: String {
        let suffix = broken ? "after_" : "emotion_"
        switch mood {
        case .happy, .excited: return suffix + "happy"
        case .angry: return broken ? "after_angry" : "emotion_angry"
        default: return "emotion_normal"
        }
    }

    var body: some View {
        Image(imageName)
            .resizable()
            .aspectRatio(contentMode: .fit)
            .frame(maxWidth: 260, maxHeight: 280)
            .shadow(color: mood == .angry ? .red.opacity(0.55) : .black.opacity(0.55), radius: mood == .angry ? 34 : 22)
            .scaleEffect(scale)
            .animation(.spring(response: 0.35, dampingFraction: 0.62), value: scale)
    }
}

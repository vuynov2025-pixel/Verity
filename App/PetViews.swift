import SwiftUI

// MARK: - Home

struct PetHomeView: View {
    @ObservedObject var model: PetModel
    @ObservedObject var scare: ScareController
    @StateObject private var dread = Dread.shared
    @State private var bounce: CGFloat = 1
    @State private var floatUp = false

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                LampCeiling(broken: dread.lampsBroken, night: dread.nightMode)
                    .frame(height: 96)

                header

                VStack(spacing: 10) {
                    VerityPortrait(mood: model.mood, broken: dread.lampsBroken, scale: bounce)
                        .offset(y: floatUp ? -5 : 5)
                        .onTapGesture {
                            if model.mood == .angry {
                                model.disturb()
                                return
                            }
                            model.pet()
                            withAnimation(.spring(response: 0.25, dampingFraction: 0.45)) { bounce = 1.05 }
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                                withAnimation(.spring(response: 0.35, dampingFraction: 0.6)) { bounce = 1 }
                            }
                        }

                    Text(model.mood.label)
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundStyle(model.mood == .angry ? .red.opacity(0.9) : .white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 7)
                        .glassSurface(cornerRadius: 20, tint: (model.mood == .angry ? Color.red : .white).opacity(0.12))

                    Text(model.lastAction)
                        .font(.system(size: 12))
                        .foregroundStyle(.white.opacity(0.55))
                        .multilineTextAlignment(.center)
                }

                VStack(spacing: 10) {
                    meter("Сытость", value: model.satiety, icon: "fork.knife", tint: .orange)
                    meter("Энергия", value: model.energy, icon: "bolt.fill", tint: .yellow)
                    meter("Радость", value: model.joy, icon: "heart.fill", tint: .pink)
                    meter("Доверие", value: model.trust, icon: "shield.lefthalf.filled", tint: .mint)
                    if model.anger > 0.15 {
                        meter("Злость", value: model.anger, icon: "flame.fill", tint: .red)
                    }
                }
                .padding(16)
                .glassSurface(cornerRadius: 28, tint: dread.lampsBroken ? .red.opacity(0.06) : nil)

                HStack(spacing: 10) {
                    quick("Покормить", icon: "fork.knife", tint: .orange) { model.feed() }
                    quick("Играть", icon: "tennisball.fill", tint: .green) { model.play() }
                    quick(model.sleeping ? "Разбудить" : "Спать", icon: model.sleeping ? "sun.max.fill" : "moon.fill", tint: .indigo) {
                        model.toggleSleep()
                    }
                }

                Spacer(minLength: 8)

                if model.mood != .angry && !dread.lampsBroken {
                    Text(dread.nightMode ? "ночь длится" : "не смотри в глаза слишком долго")
                        .font(.system(size: 10, weight: .medium))
                        .kerning(1.2)
                        .foregroundStyle(.white.opacity(0.28))
                        .padding(.bottom, 6)
                }
            }
            .padding(.horizontal, 16)
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 2.4).repeatForever(autoreverses: true)) {
                floatUp = true
            }
        }
    }

    private var header: some View {
        HStack(alignment: .bottom) {
            VStack(alignment: .leading, spacing: 2) {
                Text(model.name)
                    .font(.system(size: 30, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                Text("\(model.levelTitle) · \(model.ageDays) дн. вместе")
                    .font(.system(size: 12))
                    .foregroundStyle(.white.opacity(0.5))
            }
            Spacer()
        }
    }

    private func meter(_ title: String, value: Double, icon: String, tint: Color) -> some View {
        VStack(spacing: 6) {
            HStack {
                Image(systemName: icon)
                    .font(.system(size: 12))
                    .foregroundStyle(tint)
                Text(title)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.white.opacity(0.8))
                Spacer()
                Text("\(Int(value * 100))%")
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.5))
                    .contentTransition(.numericText())
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(.white.opacity(0.09))
                    Capsule()
                        .fill(LinearGradient(colors: [tint.opacity(0.8), tint], startPoint: .leading, endPoint: .trailing))
                        .frame(width: max(6, geo.size.width * min(max(value, 0), 1)))
                        .shadow(color: tint.opacity(0.45), radius: 6)
                }
            }
            .frame(height: 7)
        }
    }

    private func quick(_ title: String, icon: String, tint: Color, action: @escaping () -> Void) -> some View {
        Button {
            action()
        } label: {
            VStack(spacing: 5) {
                Image(systemName: icon)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(tint)
                Text(title)
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.8))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .glassSurface(cornerRadius: 20, tint: tint.opacity(0.14), interactive: true)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Care

struct CareView: View {
    @ObservedObject var model: PetModel
    @StateObject private var dread = Dread.shared
    @State private var taps = 0

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                title("Уход", "Чем занять \(model.name)")

                careCard("Покормить", "Сытость растёт, злость падает", icon: "fork.knife", tint: .orange, disabled: model.satiety > 0.95) {
                    model.feed()
                }
                careCard("Поиграть", "Радость растёт, энергия падает", icon: "tennisball.fill", tint: .green, disabled: model.energy < 0.15) {
                    model.play()
                }
                careCard("Погладить", "Осторожно: он не любит лишние касания", icon: "hand.tap.fill", tint: .pink, disabled: false) {
                    model.pet()
                }
                careCard(model.sleeping ? "Разбудить" : "Уложить спать", "Сон восстанавливает энергию", icon: "moon.stars.fill", tint: .indigo, disabled: false) {
                    model.toggleSleep()
                }

                Button {
                    taps += 1
                    Haptics.rigid()
                    model.disturb()
                    if taps >= 3 {
                        taps = 0
                        model.anger = 0.95
                    }
                } label: {
                    VStack(spacing: 4) {
                        Text("Потыкать в стекло")
                            .font(.system(size: 13, weight: .semibold))
                        Text("Ему это не нравится")
                            .font(.system(size: 10))
                            .opacity(0.6)
                    }
                    .foregroundStyle(.red.opacity(0.85))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .glassSurface(cornerRadius: 20, tint: .red.opacity(0.14), interactive: true)
                }
                .buttonStyle(.plain)

                if model.needsAttention {
                    Text("\(model.name) нуждается в заботе")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(.orange)
                }

                Text(dread.lampsBroken ? "лампы не работают" : "свет мигает")
                    .font(.system(size: 10))
                    .kerning(1.5)
                    .foregroundStyle(.white.opacity(0.25))
                    .padding(.top, 6)
            }
            .padding(.horizontal, 16)
        }
    }

    private func title(_ title: String, _ subtitle: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.system(size: 28, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
            Text(subtitle)
                .font(.system(size: 12))
                .foregroundStyle(.white.opacity(0.5))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 14)
    }

    private func careCard(_ title: String, _ subtitle: String, icon: String, tint: Color, disabled: Bool, action: @escaping () -> Void) -> some View {
        Button {
            action()
        } label: {
            HStack(spacing: 14) {
                Image(systemName: icon)
                    .font(.system(size: 19, weight: .semibold))
                    .foregroundStyle(tint)
                    .frame(width: 42, height: 42)
                    .background(Circle().fill(tint.opacity(0.14)))

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.white.opacity(disabled ? 0.45 : 0.95))
                    Text(subtitle)
                        .font(.system(size: 11))
                        .foregroundStyle(.white.opacity(0.45))
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                }
                Spacer()
            }
            .padding(14)
            .glassSurface(cornerRadius: 22, tint: tint.opacity(0.07), interactive: true)
            .opacity(disabled ? 0.6 : 1)
        }
        .buttonStyle(.plain)
        .disabled(disabled)
    }
}

// MARK: - Stats

struct StatsView: View {
    @ObservedObject var model: PetModel

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Статистика")
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                    Text("Как менялось состояние")
                        .font(.system(size: 12))
                        .foregroundStyle(.white.opacity(0.5))
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, 14)

                GlassCard(title: "Настроение за время", subtitle: "Последние 24 отметки") {
                    MoodChart(values: model.history)
                        .frame(height: 140)
                }

                HStack(spacing: 10) {
                    tile("Наблюдений", "\(model.heartBeat)", .cyan)
                    tile("Дней", "\(model.ageDays)", .purple)
                }

                GlassCard(title: "Метки", subtitle: "Что уже случилось") {
                    VStack(spacing: 8) {
                        mark("Первый корм", model.satiety > 0.7)
                        mark("Полное доверие", model.trust > 0.9)
                        mark("Идеальный день", model.satiety > 0.8 && model.joy > 0.8 && model.energy > 0.8)
                        mark("Неделя вместе", model.ageDays >= 7)
                    }
                }
                .padding(.bottom, 8)
            }
            .padding(.horizontal, 16)
        }
    }

    private func tile(_ title: String, _ value: String, _ tint: Color) -> some View {
        VStack(spacing: 3) {
            Text(value)
                .font(.system(size: 22, weight: .bold, design: .rounded))
                .foregroundStyle(tint)
            Text(title)
                .font(.system(size: 10))
                .foregroundStyle(.white.opacity(0.5))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .glassSurface(cornerRadius: 20, tint: tint.opacity(0.1))
    }

    private func mark(_ title: String, _ unlocked: Bool) -> some View {
        HStack(spacing: 10) {
            Image(systemName: unlocked ? "checkmark.seal.fill" : "seal")
                .font(.system(size: 13))
                .foregroundStyle(unlocked ? .mint : .white.opacity(0.28))
            Text(title)
                .font(.system(size: 12, weight: unlocked ? .semibold : .regular))
                .foregroundStyle(.white.opacity(unlocked ? 0.9 : 0.42))
            Spacer()
        }
    }
}

struct MoodChart: View {
    let values: [Double]

    var body: some View {
        GeometryReader { geo in
            let count = max(values.count, 2)
            let stepX = geo.size.width / CGFloat(count - 1)
            ZStack(alignment: .bottomLeading) {
                Path { path in
                    for index in values.indices {
                        let x = CGFloat(index) * stepX
                        let y = geo.size.height * (1 - CGFloat(min(max(values[index], 0), 1)))
                        if index == 0 {
                            path.move(to: CGPoint(x: x, y: y))
                        } else {
                            path.addLine(to: CGPoint(x: x, y: y))
                        }
                    }
                }
                .stroke(
                    LinearGradient(colors: [.cyan, .mint], startPoint: .leading, endPoint: .trailing),
                    style: StrokeStyle(lineWidth: 2.2, lineCap: .round, lineJoin: .round)
                )
            }
        }
    }
}

// MARK: - Settings

struct SettingsView: View {
    @ObservedObject var model: PetModel
    @StateObject private var dread = Dread.shared
    @State private var confirmReset = false
    @State private var confirmDark = false

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Настройки")
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                    Text("Свет и память")
                        .font(.system(size: 12))
                        .foregroundStyle(.white.opacity(0.5))
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, 14)

                GlassCard(title: "Имя", subtitle: "Как называть питомца") {
                    TextField("Имя", text: $model.name)
                        .textFieldStyle(.plain)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(12)
                        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(.white.opacity(0.07)))
                }

                GlassCard(title: "Атмосфера", subtitle: "Что включено сейчас") {
                    VStack(spacing: 8) {
                        row("Лампы", dread.lampsBroken ? "разбиты" : "горят", dread.lampsBroken)
                        row("Ночной режим", dread.nightMode ? "включён" : "выключен", dread.nightMode)
                    }
                }

                Button {
                    confirmDark = true
                } label: {
                    VStack(spacing: 3) {
                        Text("Тёмная комната")
                            .font(.system(size: 14, weight: .semibold))
                        Text("Гаснет свет и меняется иконка")
                            .font(.system(size: 10))
                            .opacity(0.55)
                    }
                    .foregroundStyle(.white.opacity(0.85))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                    .glassSurface(cornerRadius: 20, tint: .purple.opacity(0.16), interactive: true)
                }
                .buttonStyle(.plain)

                Button {
                    confirmReset = true
                } label: {
                    VStack(spacing: 3) {
                        Text("Начать все сначала (67)")
                            .font(.system(size: 14, weight: .bold))
                        Text("Починить лампы и вернуть свет")
                            .font(.system(size: 10))
                            .opacity(0.55)
                    }
                    .foregroundStyle(.red.opacity(0.9))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .glassSurface(cornerRadius: 20, tint: .red.opacity(0.16), interactive: true)
                }
                .buttonStyle(.plain)

                Text("Версия 1.0.0 · 67")
                    .font(.system(size: 10))
                    .foregroundStyle(.white.opacity(0.22))
                    .padding(.top, 8)
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 12)
        }
        .alert("Тёмная комната?", isPresented: $confirmDark) {
            Button("Отмена", role: .cancel) {}
            Button("Погасить свет", role: .destructive) {
                dread.setNight(true)
                Haptics.warning()
            }
        }
        .alert("Начать все сначала?", isPresented: $confirmReset) {
            Button("Отмена", role: .cancel) {}
            Button("Начать (67)", role: .destructive) {
                model.reset()
                Haptics.success()
            }
        } message: {
            Text("Свет вернётся, лампы починятся, иконка станет прежней.")
        }
    }

    private func row(_ title: String, _ value: String, _ bad: Bool) -> some View {
        HStack {
            Text(title)
                .font(.system(size: 13))
                .foregroundStyle(.white.opacity(0.65))
            Spacer()
            Text(value)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(bad ? .red.opacity(0.85) : .white.opacity(0.9))
        }
    }
}

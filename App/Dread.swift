import SwiftUI
import UIKit
import AVFoundation
import os.log

// MARK: - Dread

@MainActor
final class Dread: ObservableObject {
    static let shared = Dread()

    @Published var nightMode: Bool
    @Published var lampsBroken: Bool

    private var player: AVAudioPlayer?
    private var standby: AVAudioPlayer?

    init() {
        nightMode = UserDefaults.standard.bool(forKey: "verity.night")
        lampsBroken = UserDefaults.standard.bool(forKey: "verity.lampsBroken")
        prepareAudioSession()
    }

    private func prepareAudioSession() {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .default, options: [.duckOthers])
        try? session.setActive(true)
    }

    func setNight(_ value: Bool) {
        nightMode = value
        UserDefaults.standard.set(value, forKey: "verity.night")
        applyAlternateIcon()
    }

    func explodeLamps() {
        lampsBroken = true
        UserDefaults.standard.set(true, forKey: "verity.lampsBroken")
        applyAlternateIcon()
    }

    func resetEverything() {
        lampsBroken = false
        nightMode = false
        UserDefaults.standard.set(false, forKey: "verity.lampsBroken")
        UserDefaults.standard.set(false, forKey: "verity.night")
        applyAlternateIcon()
    }

    private func applyAlternateIcon() {
        let target = (lampsBroken || nightMode) ? "AppIconAfter" : nil
        Task { @MainActor in
            guard UIApplication.shared.supportsAlternateIcons else { return }
            UIApplication.shared.setAlternateIconName(target) { error in
                if let error {
                    os_log("icon switch failed: %{public}@", error.localizedDescription)
                }
            }
        }
    }

    /// Warm the player up so playback starts instantly when the scare lands.
    func preloadJumpscare() {
        guard player == nil else { return }
        prepareAudioSession()
        var url = Bundle.main.url(forResource: "jumpscare", withExtension: "mp3")
        if url == nil {
            url = Bundle.main.url(forResource: "loud-jumpscare-1-real", withExtension: "mp3")
        }
        guard let url else { return }
        player = try? AVAudioPlayer(contentsOf: url)
        player?.prepareToPlay()
        player?.volume = 1.0

        standby = try? AVAudioPlayer(contentsOf: url)
        standby?.prepareToPlay()
        standby?.volume = 0
    }

    func playStandbyLoop() {
        guard let standby else { return }
        standby.volume = 0
        standby.numberOfLoops = -1
        standby.play()
    }

    func silenceStandby() {
        standby?.pause()
        standby?.stop()
    }

    /// Loud scare. Calls back on the main thread when playback finishes.
    func playJumpscare(onFinished: @escaping () -> Void) {
        prepareAudioSession()
        guard let player else {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.2, execute: onFinished)
            return
        }
        player.currentTime = 0
        player.volume = 1.0
        player.numberOfLoops = 0
        player.play()
        let remaining = max(0.4, player.duration - player.currentTime)
        DispatchQueue.main.asyncAfter(deadline: .now() + remaining + 0.15, execute: onFinished)
    }

    func timeForJumpscare() {
        Task { @MainActor in
            explodeLamps()
        }
    }
}

// MARK: - Scare controller

@MainActor
final class ScareController: ObservableObject {
    @Published var stage: Stage = .idle
    @Published var zoomTarget: CGFloat = 0

    enum Stage {
        case idle
        case plunge
    }

    private var timer: Timer?

    func start() {
        guard stage == .idle else { return }
        Haptics.rigid()
        Dread.shared.preloadJumpscare()
        Dread.shared.explodeLamps()
        standbyLooping = true
        stage = .plunge
        zoomTarget = 0
        Dread.shared.playStandbyLoop()
    }

    private var standbyLooping = false

    func beginZoom() {
        guard stage == .plunge else { return }
        Haptics.warning()
        withAnimation(.easeInOut(duration: 5.0)) {
            zoomTarget = 1
        }
        timer = Timer.scheduledTimer(withTimeInterval: 5.0, repeats: false) { [weak self] _ in
            Task { @MainActor in self?.closeIn() }
        }
    }

    private func closeIn() {
        Dread.shared.preloadJumpscare()
        withAnimation(.spring(response: 0.12, dampingFraction: 0.9)) {
            zoomTarget = 1.12
        }
        Dread.shared.playJumpscare { [weak self] in
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                self?.crash()
            }
        }
    }

    private func crash() {
        Dread.shared.silenceStandby()
        UserDefaults.standard.set(true, forKey: "verity.crashed")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
            UIApplication.shared.perform(Selector(("suspend")))
            exit(67)
        }
    }

    func cancel() {
        timer?.invalidate()
        timer = nil
        stage = .idle
        zoomTarget = 0
        Dread.shared.silenceStandby()
    }
}

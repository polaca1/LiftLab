import AVFoundation
import UIKit

@MainActor
final class Soundscape {
    private var music: AVAudioPlayer?
    private var fibre: AVAudioPlayer?
    private var seat: AVAudioPlayer?
    private var musicEnabled = true
    private var effectsEnabled = true
    private var hapticsEnabled = true
    private var gripping = false
    private var lastNotch: TimeInterval = 0
    private let texture = UIImpactFeedbackGenerator(style: .soft)
    private let stop = UIImpactFeedbackGenerator(style: .rigid)

    func configure(music: Bool, effects: Bool, haptics: Bool) {
        musicEnabled = music
        effectsEnabled = effects
        hapticsEnabled = haptics
        self.music?.setVolume(musicLevel, fadeDuration: 0.15)
        if !effects { fibre?.stop(); seat?.stop() }
    }

    func enter(_ shot: Shot) {
        if music == nil {
            try? AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default)
            music = player("LiftLabScore")
            fibre = player("RopeFibre", suffix: "wav")
            seat = player("RopeSeat", suffix: "wav")
            music?.numberOfLoops = -1
            fibre?.numberOfLoops = -1
        }
        music?.currentTime = shot.musicCue
        music?.volume = 0
        music?.play()
        music?.setVolume(musicLevel, fadeDuration: 0.28)
        texture.prepare()
        stop.prepare()
    }

    func move(speed: Double, moving: Bool, notch: Bool) {
        let amount = Float(min(speed / 2.2, 1))
        if !gripping {
            gripping = true
            music?.setVolume(musicLevel, fadeDuration: 0.12)
        }
        if effectsEnabled, let fibre {
            fibre.rate = (moving ? 0.66 : 0.79) + amount * 0.68
            let level = (moving ? Float(0.13) : 0.19) + amount * (moving ? 0.35 : 0.50)
            if !fibre.isPlaying {
                fibre.volume = 0
                fibre.play()
            }
            fibre.setVolume(level, fadeDuration: 0.04)
        }
        let now = ProcessInfo.processInfo.systemUptime
        if notch && hapticsEnabled && now - lastNotch > 0.080 {
            lastNotch = now
            texture.impactOccurred(intensity: CGFloat((moving ? 0.22 : 0.38) + amount * 0.34))
        }
    }

    func seat(moving: Bool) {
        if effectsEnabled, let seat {
            seat.currentTime = 0
            seat.rate = moving ? 0.82 : 1
            seat.volume = moving ? 0.48 : 0.59
            seat.play()
        }
        if hapticsEnabled { stop.impactOccurred(intensity: moving ? 0.55 : 0.78) }
    }

    func release() {
        guard gripping else { return }
        gripping = false
        // Pause the loop immediately so it cannot make noise after the rope stops.
        fibre?.pause()
        music?.setVolume(musicLevel, fadeDuration: 0.26)
    }

    func suspend() {
        release()
        seat?.pause()
        music?.pause()
    }

    func resume() {
        music?.volume = musicLevel
        music?.play()
    }

    private var musicLevel: Float {
        musicEnabled ? (gripping ? 0.19 : 0.36) : 0
    }

    private func player(_ name: String, suffix: String = "m4a") -> AVAudioPlayer? {
        guard let url = Bundle.main.url(forResource: name, withExtension: suffix),
              let player = try? AVAudioPlayer(contentsOf: url) else { return nil }
        player.enableRate = true
        player.prepareToPlay()
        return player
    }
}

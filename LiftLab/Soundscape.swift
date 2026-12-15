import AVFoundation
import UIKit

@MainActor
final class Soundscape {
    private let score = ReactiveScore()
    private var fibre: AVAudioPlayer?
    private var seat: AVAudioPlayer?
    private var effectsEnabled = true
    private var hapticsEnabled = true
    private var loaded = false
    private var gripping = false
    private var lastNotch: TimeInterval = 0
    private let texture = UIImpactFeedbackGenerator(style: .soft)
    private let stop = UIImpactFeedbackGenerator(style: .rigid)

    func configure(music: Bool, effects: Bool, haptics: Bool) {
        score.enabled = music
        effectsEnabled = effects
        hapticsEnabled = haptics
        if !effects { fibre?.stop(); seat?.stop() }
    }

    func move(speed: Double, moving: Bool, notch: Bool) {
        let amount = Float(min(speed / 2.2, 1))
        gripping = true
        score.tension = 0.22 + amount * 0.78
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

    func tick() { score.tick() }

    func release() {
        guard gripping else { return }
        gripping = false
        fibre?.pause()
        score.tension = 0
    }

    func suspend() {
        release()
        seat?.pause()
        score.pause()
    }

    func resume() {
        if !loaded {
            loaded = true
            try? AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default)
            fibre = loadEffect("RopeFibre")
            seat = loadEffect("RopeSeat")
            fibre?.numberOfLoops = -1
        }
        score.play()
        texture.prepare()
        stop.prepare()
    }

    private func loadEffect(_ name: String) -> AVAudioPlayer? {
        guard let url = Bundle.main.url(forResource: name, withExtension: "wav"),
              let player = try? AVAudioPlayer(contentsOf: url) else { return nil }
        player.enableRate = true
        player.prepareToPlay()
        return player
    }
}

/// One streamed track. Interaction changes the mix without seeking or replacing it.
@MainActor
private final class ReactiveScore {
    let engine = AVAudioEngine()
    let node = AVAudioPlayerNode()
    let filter = AVAudioUnitEQ(numberOfBands: 1)
    var enabled = true
    var tension: Float = 0
    private var file: AVAudioFile?
    private var mix: Float = 0
    private var tone: Float = 0

    func play() {
        if file == nil {
            guard let url = Bundle.main.url(forResource: "LiftLabScore", withExtension: "m4a"),
                  let resource = try? AVAudioFile(forReading: url) else { return }
            engine.attach(node)
            engine.attach(filter)
            engine.connect(node, to: filter, format: resource.processingFormat)
            engine.connect(filter, to: engine.mainMixerNode, format: resource.processingFormat)
            let band = filter.bands[0]
            band.filterType = .lowPass
            band.frequency = 740
            band.bypass = false
            node.volume = 0
            file = resource
            enqueue()
            enqueue()
        }
        if !engine.isRunning { try? engine.start() }
        if engine.isRunning && !node.isPlaying { node.play() }
    }

    func tick() {
        guard file != nil else { return }
        let targetVolume: Float = enabled ? 0.34 - tension * 0.13 : 0
        mix += (targetVolume - mix) * 0.20
        tone += (tension - tone) * 0.18
        node.volume = mix
        filter.bands[0].frequency = 740 + tone * 2_500
    }

    func pause() {
        node.pause()
        engine.pause()
    }

    private func enqueue() {
        guard let file else { return }
        node.scheduleFile(file, at: nil, completionCallbackType: .dataConsumed) { [weak self] _ in
            Task { @MainActor in self?.enqueue() }
        }
    }
}

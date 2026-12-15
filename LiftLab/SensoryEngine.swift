import AVFoundation
import CoreHaptics
import UIKit

/// Local synthesized audio; no recording, permissions, downloads, or analytics.
final class SensoryEngine {
    private var haptics: CHHapticEngine?
    private var audio: AVAudioPlayer?
    var volume: Float = 0.35
    var enabled = true
    private var lastPulse = Date.distantPast

    func prepare() {
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else { return }
        do {
            haptics = try CHHapticEngine()
            haptics?.resetHandler = { [weak self] in try? self?.haptics?.start() }
            try haptics?.start()
        } catch { haptics = nil }
    }
    func pulse(success: Bool = false, strength: Float = 0.35) {
        guard success || Date().timeIntervalSince(lastPulse) > 0.085 else { return }
        lastPulse = Date()
        if enabled {
            if let haptics {
                let event = CHHapticEvent(eventType: .hapticTransient, parameters: [
                    .init(parameterID: .hapticIntensity, value: success ? 0.8 : strength),
                    .init(parameterID: .hapticSharpness, value: success ? 0.65 : 0.2)
                ], relativeTime: 0)
                do {
                    try haptics.start()
                    let pattern = try CHHapticPattern(events: [event], parameters: [])
                    try haptics.makePlayer(with: pattern).start(atTime: 0)
                } catch { UIImpactFeedbackGenerator(style: .soft).impactOccurred() }
            } else { UIImpactFeedbackGenerator(style: .soft).impactOccurred() }
        }
        guard volume > 0 else { return }
        // 16-bit mono PCM WAV: a brief decaying tone, generated on device.
        let rate = 22050, count = success ? 5500 : 650
        var pcm = Data()
        func append<T: FixedWidthInteger>(_ value: T, to data: inout Data) {
            var little = value.littleEndian
            withUnsafeBytes(of: &little) { data.append(contentsOf: $0) }
        }
        for i in 0..<count {
            let t = Double(i) / Double(rate)
            let envelope = pow(1 - Double(i) / Double(count), 2)
            let frequency = success ? 660.0 : 145.0
            let sample = Int16(sin(t * frequency * 2 * .pi) * envelope * 7000)
            append(sample, to: &pcm)
        }
        var wav = Data("RIFF".utf8)
        append(UInt32(36 + pcm.count), to: &wav)
        wav.append(Data("WAVEfmt ".utf8))
        append(UInt32(16), to: &wav); append(UInt16(1), to: &wav)
        append(UInt16(1), to: &wav); append(UInt32(rate), to: &wav)
        append(UInt32(rate * 2), to: &wav); append(UInt16(2), to: &wav)
        append(UInt16(16), to: &wav); wav.append(Data("data".utf8))
        append(UInt32(pcm.count), to: &wav); wav.append(pcm)
        do {
            try AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default)
            audio = try AVAudioPlayer(data: wav)
            audio?.volume = volume
            audio?.play()
        } catch { audio = nil }
    }
    func stop() {
        audio?.stop()
        haptics?.stop(completionHandler: nil)
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }
}

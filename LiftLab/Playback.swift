import AVFoundation
import Foundation
import Observation

@MainActor
@Observable
final class Playback {
    private(set) var position: Double = 0
    private(set) var running = false
    private(set) var playing = false
    private(set) var currentShot = Shot.opening
    private(set) var secondCaption = false
    var hasEnded: Bool { playing && position >= Shot.duration }

    @ObservationIgnored private var startTime: TimeInterval = 0
    @ObservationIgnored private var startPosition: Double = 0
    @ObservationIgnored private var player: AVAudioPlayer?

    func play(muted: Bool) {
        if hasEnded { seek(to: 0) }
        if player == nil, let url = Bundle.main.url(forResource: "LiftLabScore", withExtension: "m4a") {
            try? AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default)
            player = try? AVAudioPlayer(contentsOf: url)
            player?.prepareToPlay()
        }
        playing = true
        player?.volume = muted ? 0 : 0.72
        player?.currentTime = position
        player?.play()
        startPosition = position
        startTime = ProcessInfo.processInfo.systemUptime
        running = true
    }

    func sample() {
        guard running else { return }
        position = min(Shot.duration, startPosition + ProcessInfo.processInfo.systemUptime - startTime)
        updateChapter()
        if position >= Shot.duration {
            running = false
            player?.pause()
        }
    }

    func pause() {
        sample()
        running = false
        player?.pause()
    }

    func seek(to time: Double) {
        position = min(max(time, 0), Shot.duration)
        startPosition = position
        startTime = ProcessInfo.processInfo.systemUptime
        player?.currentTime = position
        updateChapter()
        if hasEnded { pause() }
    }

    private func updateChapter() {
        let shot = Shot.at(position)
        let second = (shot == .fixed && position >= 46) || (shot == .moving && position >= 92)
        if currentShot != shot { currentShot = shot }
        if secondCaption != second { secondCaption = second }
    }

    func mute(_ muted: Bool) {
        player?.volume = muted ? 0 : 0.72
    }
}

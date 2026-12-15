import Foundation
import Observation

@MainActor
@Observable
final class Playback {
    private(set) var run = LiftRun(shot: .opening)
    private(set) var cameraProgress: Float = 0
    private(set) var contact: Float = 0
    var shot: Shot { run.shot }
    var pullingEnabled: Bool { run.shot.canPull && !run.complete }

    @ObservationIgnored private let sound = Soundscape()
    @ObservationIgnored private var lastMovement: TimeInterval = 0
    @ObservationIgnored private var shotBegan = ProcessInfo.processInfo.systemUptime
    @ObservationIgnored private var suspended = false

    func configure(music: Bool, effects: Bool, haptics: Bool) {
        sound.configure(music: music, effects: effects, haptics: haptics)
    }

    func advance(reduceMotion: Bool) {
        guard !shot.canPull || run.complete else { return }
        release()
        shotBegan = ProcessInfo.processInfo.systemUptime
        let next = shot.next
        run = LiftRun(shot: next)
        cameraProgress = reduceMotion ? 1 : 0
        if next == .opening {
            sound.suspend()
        } else {
            sound.enter(next)
        }
    }

    func pull(_ distance: Double, interval: Double) {
        guard !suspended, pullingEnabled else { return }
        var result = run
        let previous = result.rope
        let movement = result.pull(distance)
        guard movement != 0 else { return }

        let speed = min(abs(movement) / max(interval, 1.0 / 90), 3)
        contact = min(Float(speed / 1.8), 1)
        lastMovement = ProcessInfo.processInfo.systemUptime
        run = result
        // Two separate seat sounds in the paired demonstration.
        let fixedSeated = shot == .parallel && previous < 1 && result.rope >= 1
        let passedNotch = Int(previous * 8) != Int(result.rope * 8)
        if result.complete || fixedSeated {
            sound.seat(moving: shot != .fixed && !fixedSeated)
        }
        if result.complete {
            release()
        } else {
            sound.move(speed: speed, moving: shot == .moving || (shot == .parallel && result.rope >= 1), notch: passedNotch && !fixedSeated)
        }
    }

    func step(_ metres: Double) {
        pull(metres, interval: 0.22)
    }

    func release() {
        let hadContact = contact > 0
        if hadContact { contact = 0 }
        sound.release()
    }

    func tick(reduceMotion: Bool) {
        guard !suspended else { return }
        let now = ProcessInfo.processInfo.systemUptime
        if contact > 0 && now - lastMovement > 0.10 { release() }
        if cameraProgress < 1 {
            let time = Float(min(max((now - shotBegan) / 0.85, 0), 1))
            cameraProgress = reduceMotion ? 1 : time * time * (3 - 2 * time)
        }
    }

    func pause() {
        suspended = true
        release()
        sound.suspend()
    }

    func resume() {
        guard suspended else { return }
        suspended = false
        if shot != .opening { sound.resume() }
    }

    var frame: ProjectionFrame {
        let end = shot == .finish
        return ProjectionFrame(
            shot: shot,
            fixedHeight: end ? 1 : Float(run.fixed.height),
            movingHeight: end ? 1 : Float(run.moving.height),
            cameraProgress: cameraProgress,
            contact: contact
        )
    }
}

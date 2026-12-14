import Foundation

/// Ideal, frictionless pulley. SI units throughout.
struct PulleyModel {
    enum Rig: String, CaseIterable, Identifiable {
        case fixed = "Fixed", moving = "Moving"
        var id: String { rawValue }
        var advantage: Double { self == .fixed ? 1 : 2 }
    }
    var rig: Rig = .fixed
    var height: Double = 0
    let mass = 10.0
    let gravity = 9.81
    let targetHeight = 1.0
    var force: Double { mass * gravity / rig.advantage }
    var rope: Double { height * rig.advantage }
    var work: Double { force * rope }
    var potentialEnergy: Double { mass * gravity * height }
    mutating func pull(_ distance: Double) {
        height = min(targetHeight, max(0, height + distance / rig.advantage))
    }
}

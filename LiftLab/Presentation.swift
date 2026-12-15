import Foundation

enum Language: String, CaseIterable {
    case spanish = "es"
    case english = "en"

    func text(_ spanish: String, _ english: String) -> String {
        self == .spanish ? spanish : english
    }
}

enum Shot: Int {
    case opening, fixed, moving, parallel, finish

    var canPull: Bool { self == .fixed || self == .moving || self == .parallel }

    var next: Shot {
        switch self {
        case .opening: .fixed
        case .fixed: .moving
        case .moving: .parallel
        case .parallel: .finish
        case .finish: .opening
        }
    }

    var musicCue: Double {
        switch self {
        case .opening: 0
        case .fixed: 33
        case .moving: 78
        case .parallel: 129
        case .finish: 159
        }
    }
}

/// A common input, measured in metres of rope. Each mechanism has its own travel.
struct LiftRun {
    let shot: Shot
    private(set) var fixed = PulleyModel(rig: .fixed)
    private(set) var moving = PulleyModel(rig: .moving)
    private(set) var rope = 0.0

    var target: Double {
        switch shot {
        case .fixed: fixed.targetHeight * fixed.rig.advantage
        case .moving, .parallel: moving.targetHeight * moving.rig.advantage
        case .opening, .finish: 0
        }
    }

    var complete: Bool { shot.canPull && rope >= target }

    /// Return the amount the input actually moved, after applying both end stops.
    @discardableResult
    mutating func pull(_ distance: Double) -> Double {
        guard shot.canPull, distance.isFinite else { return 0 }
        let previous = rope
        rope = min(max(rope + distance, 0), target)
        // Recompute from the shared rope position. The fixed side remains seated
        // above one metre, including when rewinding the shared input from two.
        fixed.height = 0
        moving.height = 0
        if shot != .moving { fixed.pull(rope) }
        if shot != .fixed { moving.pull(rope) }
        return rope - previous
    }
}

struct ProjectionFrame {
    let shot: Shot
    let fixedHeight: Float
    let movingHeight: Float
    let cameraProgress: Float
    let contact: Float
}

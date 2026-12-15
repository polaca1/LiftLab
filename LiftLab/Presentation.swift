import Foundation

enum Language: String, CaseIterable {
    case spanish = "es"
    case english = "en"

    func text(_ spanish: String, _ english: String) -> String {
        self == .spanish ? spanish : english
    }
}

enum Shot: Int {
    case fixed, moving, parallel, finish

    var canPull: Bool { self != .finish }

    var next: Shot {
        switch self {
        case .fixed: .moving
        case .moving: .parallel
        case .parallel: .finish
        case .finish: .fixed
        }
    }
}

enum RopeSide {
    case fixed, moving

    var reach: Double { self == .fixed ? 1 : 2 }
}

/// Screen-space distance to the finite free strand, including either end.
func ropeHitDistance(_ point: CGPoint, start: CGPoint, end: CGPoint) -> CGFloat {
    let dx = end.x - start.x
    let dy = end.y - start.y
    let lengthSquared = dx * dx + dy * dy
    guard lengthSquared > 0 else { return hypot(point.x - end.x, point.y - end.y) }
    let fraction = ((point.x - start.x) * dx + (point.y - start.y) * dy) / lengthSquared
    let projection = min(max(fraction, 0), 1)
    return hypot(point.x - (start.x + projection * dx), point.y - (start.y + projection * dy))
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
        case .finish: 0
        }
    }

    var complete: Bool { shot.canPull && rope >= target }

    /// Return the amount the input actually moved, after applying both end stops.
    @discardableResult
    mutating func pull(_ distance: Double, from side: RopeSide? = nil) -> Double {
        guard shot.canPull, distance.isFinite else { return 0 }
        let previous = rope
        let limit = shot == .parallel ? min(target, side?.reach ?? target) : target
        guard previous <= limit else { return 0 }
        rope = min(max(rope + distance, 0), limit)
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
    let grasp: RopeSide?
}

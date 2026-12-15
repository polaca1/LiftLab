import RealityKit
import SwiftUI
import UIKit

private let copper = UIColor(red: 1.00, green: 0.66, blue: 0.31, alpha: 1)
private let cyan = UIColor(red: 0.39, green: 0.90, blue: 1.00, alpha: 1)

/// One persistent scene. The timeline modifies transforms rather than rebuilding meshes.
struct PulleyStage: UIViewRepresentable {
    let frame: ProjectionFrame
    let reduceMotion: Bool
    let aspect: CGFloat
    let onGrab: (RopeSide) -> Void
    let onPull: (Double, Double) -> Void
    let onRelease: () -> Void

    func makeCoordinator() -> SceneDirector { SceneDirector() }

    func makeUIView(context: Context) -> ARView {
        context.coordinator.view
    }

    func updateUIView(_ uiView: ARView, context: Context) {
        let director = context.coordinator
        director.onGrab = onGrab
        director.onPull = onPull
        director.onRelease = onRelease
        director.render(frame, reduceMotion: reduceMotion, aspect: Float(aspect))
    }
}

@MainActor
final class SceneDirector: NSObject, UIGestureRecognizerDelegate {
    let view = ARView(frame: .zero, cameraMode: .nonAR, automaticallyConfigureSession: false)
    private let camera = PerspectiveCamera()
    private let fixed = PulleyRig(moving: false, tint: copper)
    private let moving = PulleyRig(moving: true, tint: cyan)

    var onGrab: ((RopeSide) -> Void)?
    var onPull: ((Double, Double) -> Void)?
    var onRelease: (() -> Void)?

    private struct Grip {
        let side: RopeSide
        let pointsPerMetre: CGFloat
        let distance: CGFloat
    }

    private var frame: ProjectionFrame?
    private var pendingGrip: Grip?
    private var activeGrip: Grip?
    private var previousY: CGFloat = 0
    private var previousTime: TimeInterval = 0

    override init() {
        super.init()
        let drag = UIPanGestureRecognizer(target: self, action: #selector(dragRope(_:)))
        drag.maximumNumberOfTouches = 1
        drag.delegate = self
        view.addGestureRecognizer(drag)

        view.environment.background = .color(.black)
        let world = AnchorEntity(world: SIMD3<Float>(repeating: 0))
        view.scene.addAnchor(world)
        world.addChild(camera)
        world.addChild(fixed.root)
        world.addChild(moving.root)

        let key = DirectionalLight()
        key.light.color = UIColor(red: 1, green: 0.83, blue: 0.68, alpha: 1)
        key.light.intensity = 5_300
        key.look(at: [0, 0, 0], from: [-2, 4, 3], relativeTo: nil)
        world.addChild(key)

        let rim = DirectionalLight()
        rim.light.color = UIColor(red: 0.43, green: 0.70, blue: 1, alpha: 1)
        rim.light.intensity = 4_000
        rim.look(at: [0, 0, 0], from: [2, 1, -3], relativeTo: nil)
        world.addChild(rim)

        let fill = DirectionalLight()
        fill.light.intensity = 1_300
        fill.look(at: [0, 0, 0], from: [1, -2, 4], relativeTo: nil)
        world.addChild(fill)
    }

    func render(_ frame: ProjectionFrame, reduceMotion: Bool, aspect: Float) {
        self.frame = frame
        let shot = frame.shot
        let pair = shot == .parallel || shot == .finish
        let focusOnMoving = shot == .moving
        fixed.root.isEnabled = pair || !focusOnMoving
        moving.root.isEnabled = pair || focusOnMoving

        if fixed.root.isEnabled {
            fixed.root.position = [pair ? -0.99 : 0, 0, 0]
            fixed.root.scale = SIMD3(repeating: pair ? 0.79 : 1)
            fixed.update(lift: frame.fixedHeight, highlight: frame.grasp == .fixed || frame.contact > 0 || frame.fixedHeight == 1)
        }
        if moving.root.isEnabled {
            moving.root.position = [pair ? 0.99 : 0, 0, 0]
            moving.root.scale = SIMD3(repeating: pair ? 0.79 : 1)
            moving.update(lift: frame.movingHeight, highlight: frame.grasp == .moving || frame.contact > 0 || frame.movingHeight == 1)
        }

        // Hold the view steady through the pull. A cut has its own short camera move.
        let yaw: Float = reduceMotion ? 0 : (1 - frame.cameraProgress) * 0.19
        let visibleWidth: Float = pair ? 3.62 : 2.45
        let span: Float = max(3.30, visibleWidth / max(aspect, 0.35))
        let distance: Float = span * 0.94
        camera.look(at: [0, 0.12, 0], from: [sin(yaw) * distance, 0.48, cos(yaw) * distance], relativeTo: nil)
    }

    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
        guard let frame, frame.shot.canPull else { return false }
        let point = touch.location(in: view)
        var candidates: [Grip] = []
        if fixed.root.isEnabled, frame.fixedHeight < 1, let hit = hit(point, on: fixed, side: .fixed) {
            candidates.append(hit)
        }
        if moving.root.isEnabled, frame.movingHeight < 1, let hit = hit(point, on: moving, side: .moving) {
            candidates.append(hit)
        }
        pendingGrip = candidates.min { $0.distance < $1.distance }
        return pendingGrip != nil
    }

    private func hit(_ point: CGPoint, on rig: PulleyRig, side: RopeSide) -> Grip? {
        let cable = rig.freeCable
        guard let start = view.project(cable.start), let end = view.project(cable.end),
              let lowered = view.project(cable.end - [0, rig.travelPerMetre, 0]) else { return nil }
        let distance = ropeHitDistance(point, start: start, end: end)
        let pointsPerMetre = abs(lowered.y - end.y)
        guard distance <= 24, pointsPerMetre > 10 else { return nil }
        return Grip(side: side, pointsPerMetre: pointsPerMetre, distance: distance)
    }

    @objc private func dragRope(_ recognizer: UIPanGestureRecognizer) {
        let now = ProcessInfo.processInfo.systemUptime
        let y = recognizer.translation(in: view).y
        switch recognizer.state {
        case .began:
            guard let grip = pendingGrip else { return }
            activeGrip = grip
            pendingGrip = nil
            previousY = 0
            previousTime = now - 1.0 / 30
            onGrab?(grip.side)
            moveGrip(y: y, at: now)
        case .changed:
            moveGrip(y: y, at: now)
        case .ended:
            moveGrip(y: y, at: now)
            clearGrip()
        case .cancelled, .failed:
            clearGrip()
        default:
            break
        }
    }

    private func moveGrip(y: CGFloat, at time: TimeInterval) {
        guard let grip = activeGrip else { return }
        let metres = Double((y - previousY) / grip.pointsPerMetre)
        let interval = time - previousTime
        previousY = y
        previousTime = time
        onPull?(metres, interval)
    }

    private func clearGrip() {
        if activeGrip != nil { onRelease?() }
        pendingGrip = nil
        activeGrip = nil
    }
}

@MainActor
private final class PulleyRig {
    private static let unitCylinder = MeshResource.generateCylinder(height: 1, radius: 1)
    private static let radius: Float = 0.33
    private static let loadX: Float = -0.41
    private static let crownY: Float = 1.21
    private static let loadOrigin: Float = -0.98
    private static let travel: Float = 0.78
    private static let rimDepth: Float = 0.022

    let root = Entity()
    private let load = Entity()
    private let upper = Entity()
    private let lower = Entity()
    private let grip = Entity()
    private let moving: Bool
    private let ropeMaterial: UnlitMaterial
    private let highlightMaterial: UnlitMaterial
    private var straight: [ModelEntity] = []
    private var upperArc: [ModelEntity] = []
    private var lowerArc: [ModelEntity] = []
    private var highlighting: Bool?

    init(moving: Bool, tint: UIColor) {
        self.moving = moving
        ropeMaterial = UnlitMaterial(color: tint.withAlphaComponent(1))
        highlightMaterial = UnlitMaterial(color: moving ? UIColor(red: 0.70, green: 0.96, blue: 1, alpha: 1)
                                                        : UIColor(red: 1, green: 0.84, blue: 0.56, alpha: 1))

        let darkMetal = SimpleMaterial(color: UIColor(white: 0.19, alpha: 1), roughness: 0.32, isMetallic: false)
        let steel = SimpleMaterial(color: UIColor(white: 0.58, alpha: 1), roughness: 0.26, isMetallic: false)
        let enamel = SimpleMaterial(color: tint.withAlphaComponent(1), roughness: 0.41, isMetallic: false)
        let markMaterial = UnlitMaterial(color: UIColor(white: 0.27, alpha: 1))

        let beam = box([1.62, 0.075, 0.27], radius: 0.025, material: darkMetal)
        beam.position = [0, 1.62, 0]
        root.addChild(beam)
        for i in 0..<6 {
            let notch = box([0.040, 0.011, 0.012], radius: 0.003, material: markMaterial)
            notch.position = [-0.88, Self.loadOrigin + Self.travel * Float(i) / 5, 0]
            root.addChild(notch)
        }

        let hanger = box([0.095, 0.38, 0.11], radius: 0.019, material: darkMetal)
        hanger.position = [topX, 1.45, -0.12]
        root.addChild(hanger)

        makeWheel(on: upper, steel: steel, dark: darkMetal, accent: enamel)
        root.addChild(upper)
        if moving {
            makeWheel(on: lower, steel: steel, dark: darkMetal, accent: enamel)
            root.addChild(lower)
        }

        let block = box([0.57, 0.34, 0.37], radius: 0.070, material: darkMetal)
        load.addChild(block)
        let inset = box([0.44, 0.23, 0.03], radius: 0.045, material: enamel)
        inset.position = [0, 0, 0.19]
        load.addChild(inset)
        for i in [-1, 0, 1] {
            let seam = box([0.024, 0.13, 0.024], radius: 0.009, material: darkMetal)
            seam.position = [Float(i) * 0.12, 0, 0.21]
            load.addChild(seam)
        }
        if moving {
            let hook = box([0.077, 0.40, 0.14], radius: 0.027, material: steel)
            hook.position = [0, 0.30, -0.04]
            load.addChild(hook)
        }
        root.addChild(load)

        let knot = ModelEntity(mesh: .generateSphere(radius: 0.065), materials: [ropeMaterial])
        knot.scale = [0.85, 1.34, 0.81]
        grip.addChild(knot)
        let tail = cylinder(radius: 0.014, length: 0.084, material: ropeMaterial)
        tail.position = [0.017, -0.066, 0]
        tail.orientation = simd_quatf(angle: 0.24, axis: [0, 0, 1])
        grip.addChild(tail)
        root.addChild(grip)
        straight = makeRopePieces(moving ? 3 : 2)
        upperArc = makeRopePieces(20)
        if moving { lowerArc = makeRopePieces(20) }
    }

    private var topX: Float { Self.loadX + Self.radius * (moving ? 2 : 1) }

    var travelPerMetre: Float { Self.travel * root.scale.y }

    var freeCable: (start: SIMD3<Float>, end: SIMD3<Float>) {
        let crown = SIMD3<Float>(topX + Self.radius, Self.crownY, 0.055)
        return (root.convert(position: crown, to: nil), grip.position(relativeTo: nil))
    }


    func update(lift: Float, highlight: Bool) {
        let rise = lift * Self.travel
        let rope = rise * (moving ? 2 : 1)
        let upperCenter: SIMD3<Float> = [topX, Self.crownY, 0]
        upper.position = upperCenter
        upper.orientation = simd_quatf(angle: -rope / Self.radius, axis: [0, 0, 1])
        let loadY = Self.loadOrigin + rise
        load.position = [Self.loadX, loadY, 0]
        grip.position = [topX + Self.radius, 0.62 - rope, 0.055]
        arc(upperArc, around: upperCenter, above: true)

        let z: Float = 0.055
        let radius = Self.radius
        segment(straight[0], from: [topX + radius, Self.crownY, z], to: grip.position)
        if moving {
            let lowerCenter: SIMD3<Float> = [Self.loadX, loadY + 0.53, 0]
            lower.position = lowerCenter
            // The anchored left strand stays still at the tangent as the wheel rises.
            lower.orientation = simd_quatf(angle: rise / radius, axis: [0, 0, 1])
            arc(lowerArc, around: lowerCenter, above: false)
            segment(straight[1], from: [Self.loadX - radius, 1.60, z],
                    to: [Self.loadX - radius, lowerCenter.y, z])
            segment(straight[2], from: [Self.loadX + radius, lowerCenter.y, z],
                    to: [topX - radius, Self.crownY, z])
        } else {
            segment(straight[1], from: [Self.loadX, loadY + 0.17, z],
                    to: [topX - radius, Self.crownY, z])
        }
        if highlighting != highlight {
            highlighting = highlight
            for strand in straight.dropFirst() {
                strand.model?.materials = [highlight ? highlightMaterial : ropeMaterial]
            }
        }
    }

    private func makeWheel(on wheel: Entity, steel: SimpleMaterial, dark: SimpleMaterial, accent: SimpleMaterial) {
        let drum = cylinder(radius: Self.radius - 0.031, length: 0.165, material: dark)
        drum.orientation = simd_quatf(angle: .pi / 2, axis: [1, 0, 0])
        wheel.addChild(drum)
        for depth in [-0.098, 0.135] as [Float] {
            let rim = cylinder(radius: Self.radius + 0.014, length: Self.rimDepth, material: steel)
            rim.orientation = drum.orientation
            rim.position.z = depth
            wheel.addChild(rim)
        }
        let plate = cylinder(radius: Self.radius - 0.030, length: 0.025, material: dark)
        plate.orientation = drum.orientation
        plate.position.z = 0.151
        wheel.addChild(plate)

        for i in 0..<5 {
            let angle = Float(i) * 2 * .pi / 5
            let detail = box([0.18, 0.042, 0.026], radius: 0.017, material: steel)
            detail.position = [0.16 * cos(angle), 0.16 * sin(angle), 0.177]
            detail.orientation = simd_quatf(angle: angle, axis: [0, 0, 1])
            wheel.addChild(detail)
        }
        let hub = cylinder(radius: 0.083, length: 0.092, material: accent)
        hub.orientation = drum.orientation
        hub.position.z = 0.195
        wheel.addChild(hub)
    }

    private func makeRopePieces(_ count: Int) -> [ModelEntity] {
        (0..<count).map { _ in
            let piece = ModelEntity(mesh: Self.unitCylinder, materials: [ropeMaterial])
            root.addChild(piece)
            return piece
        }
    }

    private func arc(_ pieces: [ModelEntity], around center: SIMD3<Float>, above: Bool) {
        for (index, piece) in pieces.enumerated() {
            let a = Float(index) * .pi / Float(pieces.count)
            let b = Float(index + 1) * .pi / Float(pieces.count)
            let direction: Float = above ? 1 : -1
            let start: SIMD3<Float> = [center.x + Self.radius * cos(a), center.y + direction * Self.radius * sin(a), 0.055]
            let end: SIMD3<Float> = [center.x + Self.radius * cos(b), center.y + direction * Self.radius * sin(b), 0.055]
            segment(piece, from: start, to: end)
        }
    }

    private func segment(_ model: ModelEntity, from a: SIMD3<Float>, to b: SIMD3<Float>) {
        let vector = b - a
        let length = simd_length(vector)
        model.position = (a + b) / 2
        model.scale = [0.014, max(length, 0.0001) + 0.006, 0.014]
        if length > 0.0001 {
            model.orientation = simd_quatf(from: [0, 1, 0], to: vector / length)
        }
    }

    private func cylinder(radius: Float, length: Float, material: any RealityKit.Material) -> ModelEntity {
        let model = ModelEntity(mesh: Self.unitCylinder, materials: [material])
        model.scale = [radius, length, radius]
        return model
    }

    private func box(_ size: SIMD3<Float>, radius: Float, material: any RealityKit.Material) -> ModelEntity {
        ModelEntity(mesh: .generateBox(size: size, cornerRadius: radius), materials: [material])
    }
}

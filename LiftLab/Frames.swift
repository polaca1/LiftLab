import SwiftUI
import UIKit

struct RigFrame: View {
    let model: PulleyModel
    let accent: Color
    let reduceMotion: Bool
    let onPull: (Double) -> Void
    @GestureState private var translation: CGFloat = 0
    @State private var previous: CGFloat = 0

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let height = proxy.size.height
            let rig = RigLayout(size: proxy.size, model: model)
            ZStack(alignment: .topLeading) {
                RadialGradient(
                    colors: [Color(red: 0.15, green: 0.24, blue: 0.27), midnight],
                    center: .init(x: 0.40, y: 0.42), startRadius: 8, endRadius: height
                )
                Canvas { context, size in
                    drawRig(context, size: size, rig: rig)
                }
                VStack(alignment: .leading, spacing: 5) {
                    Text(model.rig == .fixed ? "FIXED PULLEY" : "MOVING PULLEY")
                        .tracking(2.4)
                        .foregroundStyle(accent)
                    Text(model.rig == .fixed ? "One supporting strand" : "Two supporting strands")
                        .foregroundStyle(ivory.opacity(0.73))
                }
                .font(.caption.monospaced())
                .padding(16)
                .accessibilityHidden(true)

                if model.height < model.targetHeight {
                    Image(systemName: "arrow.down")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(midnight)
                        .frame(width: 40, height: 40)
                        .background(accent, in: .circle)
                        .position(x: rig.freeX, y: rig.gripY)
                        .allowsHitTesting(false)
                    Rectangle()
                        .fill(.clear)
                        .contentShape(Rectangle())
                        .frame(width: max(82, width * 0.27), height: height * 0.78)
                        .position(x: rig.freeX, y: height * 0.59)
                        .gesture(DragGesture(minimumDistance: 3)
                            .updating($translation) { value, state, _ in state = value.translation.height }
                            .onChanged { value in
                                let distance = value.translation.height - previous
                                previous = value.translation.height
                                onPull(Double(distance / (height * 0.50)))
                            })
                        .onChange(of: translation) { _, value in
                            if value == 0 { previous = 0 }
                        }
                        .accessibilityHidden(true)
                }
            }
        }
        .accessibilityElement(children: .ignore)
    }

    private func drawRig(_ context: GraphicsContext, size: CGSize, rig: RigLayout) {
        let w = size.width
        let h = size.height
        let left = rig.loadX
        let radius = rig.radius
        let moving = model.rig == .moving

        for index in 0..<7 {
            let x = w * CGFloat(index) / 6
            context.stroke(line(CGPoint(x: x, y: h * 0.17), CGPoint(x: x, y: h)),
                           with: .color(ivory.opacity(0.045)), lineWidth: 1)
        }
        let beam = CGRect(x: w * 0.10, y: rig.topY - radius - 5, width: w * 0.77, height: 8)
        context.fill(Path(roundedRect: beam, cornerRadius: 3), with: .color(ivory.opacity(0.23)))

        let floor = line(CGPoint(x: w * 0.10, y: rig.loadYAtTop), CGPoint(x: left - 34, y: rig.loadYAtTop))
        context.stroke(floor, with: .color(accent.opacity(0.7)), style: StrokeStyle(lineWidth: 1, dash: [3, 5]))
        context.draw(Text("1 m").font(.caption2.monospaced()).foregroundStyle(accent),
                     at: CGPoint(x: w * 0.10, y: rig.loadYAtTop - 8), anchor: .bottomLeading)

        let rope = Path { path in
            if moving {
                path.move(to: CGPoint(x: left - radius, y: beam.midY))
                path.addLine(to: CGPoint(x: left - radius, y: rig.mobileY))
                below(&path, x: left, y: rig.mobileY, radius: radius)
            } else {
                path.move(to: CGPoint(x: left, y: rig.loadY - 22))
            }
            path.addLine(to: CGPoint(x: rig.topX - radius, y: rig.topY))
            above(&path, x: rig.topX, y: rig.topY, radius: radius)
            path.addLine(to: CGPoint(x: rig.freeX, y: rig.gripY))
        }
        context.stroke(rope, with: .color(accent.opacity(0.23)), lineWidth: 9)
        context.stroke(rope, with: .color(accent), style: StrokeStyle(lineWidth: 3, lineCap: .round))
        wheel(context, x: rig.topX, y: rig.topY, radius: radius, rotation: model.rope)
        if moving {
            wheel(context, x: left, y: rig.mobileY, radius: radius, rotation: -model.height)
            context.stroke(line(CGPoint(x: left, y: rig.mobileY + radius - 3),
                                CGPoint(x: left, y: rig.loadY - 13)), with: .color(ivory.opacity(0.62)), lineWidth: 2)
        }

        let lens = CGRect(x: left - 29, y: rig.loadY - 18, width: 58, height: 37)
        let shell = Path(roundedRect: lens, cornerRadius: 10)
        context.fill(shell, with: .color(midnight))
        context.stroke(shell, with: .color(accent.opacity(0.85)), lineWidth: 1.5)
        for offset in [-8.0, 0, 8.0] {
            let glint = CGRect(x: lens.minX + 6, y: lens.midY + offset - 1, width: lens.width - 12, height: 2)
            context.fill(Path(roundedRect: glint, cornerRadius: 1), with: .color(accent.opacity(0.47)))
        }
    }

    private func wheel(_ context: GraphicsContext, x: CGFloat, y: CGFloat, radius: CGFloat, rotation: Double) {
        let rim = Path(ellipseIn: CGRect(x: x - radius + 3, y: y - radius + 3,
                                           width: (radius - 3) * 2, height: (radius - 3) * 2))
        context.fill(rim, with: .color(midnight))
        context.stroke(rim, with: .color(ivory.opacity(0.6)), lineWidth: 1.5)
        for index in 0..<4 {
            let angle = Double(index) * .pi / 2 + (reduceMotion ? 0 : rotation * 5)
            let spoke = line(CGPoint(x: x, y: y),
                             CGPoint(x: x + cos(angle) * (radius - 7), y: y + sin(angle) * (radius - 7)))
            context.stroke(spoke, with: .color(ivory.opacity(0.37)), lineWidth: 2)
        }
        context.fill(Path(ellipseIn: CGRect(x: x - 3, y: y - 3, width: 6, height: 6)), with: .color(accent))
    }

    private func above(_ path: inout Path, x: CGFloat, y: CGFloat, radius: CGFloat) {
        path.addCurve(to: CGPoint(x: x + radius, y: y),
                      control1: CGPoint(x: x - radius, y: y - 1.33 * radius),
                      control2: CGPoint(x: x + radius, y: y - 1.33 * radius))
    }

    private func below(_ path: inout Path, x: CGFloat, y: CGFloat, radius: CGFloat) {
        path.addCurve(to: CGPoint(x: x + radius, y: y),
                      control1: CGPoint(x: x - radius, y: y + 1.33 * radius),
                      control2: CGPoint(x: x + radius, y: y + 1.33 * radius))
    }
}

private struct RigLayout {
    let size: CGSize
    let model: PulleyModel
    var radius: CGFloat { min(size.width * 0.104, 35, size.height * 0.082) }
    var loadX: CGFloat { size.width * 0.36 }
    var topX: CGFloat { loadX + radius * (model.rig == .fixed ? 1 : 2) }
    var freeX: CGFloat { topX + radius }
    var topY: CGFloat { size.height * 0.33 }
    var loadYAtTop: CGFloat { size.height * 0.68 }
    var loadY: CGFloat { loadYAtTop + size.height * 0.20 * (1 - model.height) }
    var mobileY: CGFloat { loadY - radius - 18 }
    var gripY: CGFloat { size.height * (0.41 + 0.20 * model.rope) }
}

struct CoastFrame: View {
    let lit: Bool
    let reduceMotion: Bool

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30, paused: reduceMotion)) { frame in
            let time = reduceMotion ? 0 : frame.date.timeIntervalSinceReferenceDate
            GeometryReader { proxy in
                let image = UIImage(named: "Coast")
                let cover = image.map { CoastCrop(imageSize: $0.size, viewport: proxy.size) }
                ZStack(alignment: .topLeading) {
                    if let image, let cover {
                        Image(uiImage: image)
                            .resizable()
                            .frame(width: cover.size.width, height: cover.size.height)
                            .offset(x: cover.origin.x, y: cover.origin.y)
                    } else {
                        RadialGradient(colors: [Color(red: 0.22, green: 0.42, blue: 0.49), midnight],
                                       center: .init(x: 0.63, y: 0.24), startRadius: 0, endRadius: 280)
                    }
                    Canvas { context, size in
                        drawCoast(context, size: size, time: time, paintedLamp: cover?.lamp)
                    }
                    LinearGradient(colors: [.clear, midnight.opacity(0.37)], startPoint: .center, endPoint: .bottom)
                }
                .frame(width: proxy.size.width, height: proxy.size.height, alignment: .topLeading)
                .clipped()
            }
        }
    }

    private func drawCoast(_ context: GraphicsContext, size: CGSize, time: Double, paintedLamp: CGPoint?) {
        let w = size.width
        let h = size.height
        let lamp = paintedLamp ?? CGPoint(x: w * 0.66, y: h * 0.31)
        if paintedLamp == nil {
            let shore = Path { p in
                p.move(to: CGPoint(x: w * 0.31, y: h * 0.68))
                p.addLines([CGPoint(x: w * 0.54, y: h * 0.56), CGPoint(x: w * 0.72, y: h * 0.52),
                            CGPoint(x: w, y: h * 0.57), CGPoint(x: w, y: h * 0.74),
                            CGPoint(x: w * 0.31, y: h * 0.68)])
                p.closeSubpath()
            }
            context.fill(shore, with: .color(midnight))
            let tower = Path { p in
                p.addLines([CGPoint(x: lamp.x - w * 0.024, y: lamp.y),
                            CGPoint(x: lamp.x + w * 0.024, y: lamp.y),
                            CGPoint(x: lamp.x + w * 0.041, y: h * 0.58),
                            CGPoint(x: lamp.x - w * 0.041, y: h * 0.58)])
                p.closeSubpath()
            }
            context.fill(tower, with: .linearGradient(.init(colors: [ivory.opacity(0.80), midnight]),
                                                       startPoint: CGPoint(x: lamp.x - 12, y: lamp.y),
                                                       endPoint: CGPoint(x: lamp.x + 30, y: lamp.y)))
        }

        for index in 0..<16 {
            let y = h * (0.68 + Double(index) * 0.021)
            let x = w * Double((index * 37) % 97) / 100
            let swell = sin(time * 0.7 + Double(index) * 1.7)
            let wave = Path { p in
                p.move(to: CGPoint(x: x - 42, y: y))
                p.addQuadCurve(to: CGPoint(x: x + 44, y: y),
                               control: CGPoint(x: x + swell * 8, y: y - 4))
            }
            context.stroke(wave, with: .color(seafoam.opacity(0.10 + swell * 0.035)), lineWidth: 1)
        }

        if lit {
            let angle = sin(time * 0.38) * h * 0.14
            let beam = Path { p in
                p.move(to: lamp)
                p.addLine(to: CGPoint(x: -10, y: lamp.y + angle - h * 0.22))
                p.addLine(to: CGPoint(x: -10, y: lamp.y + angle + h * 0.18))
                p.closeSubpath()
            }
            context.fill(beam, with: .linearGradient(.init(colors: [amber.opacity(0.8), amber.opacity(0.03)]),
                                                      startPoint: lamp, endPoint: CGPoint(x: 0, y: lamp.y)))
            let halo = Path(ellipseIn: CGRect(x: lamp.x - 27, y: lamp.y - 27, width: 54, height: 54))
            context.fill(halo, with: .radialGradient(.init(colors: [ivory, amber.opacity(0)]),
                                                     center: lamp, startRadius: 2, endRadius: 27))
        }
    }
}

/// Keep the animated beam attached to the lantern as the image crops.
private struct CoastCrop {
    let size: CGSize
    let origin: CGPoint
    let lamp: CGPoint

    init(imageSize: CGSize, viewport: CGSize) {
        let scale = max(viewport.width / imageSize.width, viewport.height / imageSize.height)
        let size = CGSize(width: imageSize.width * scale, height: imageSize.height * scale)
        self.size = size
        let source = CGPoint(x: size.width * 0.668, y: size.height * 0.342)
        let x = (viewport.width - size.width) / 2
        let y = min(0, max(viewport.height - size.height, viewport.height * 0.34 - source.y))
        origin = CGPoint(x: x, y: y)
        lamp = CGPoint(x: x + source.x, y: y + source.y)
    }
}

private func line(_ start: CGPoint, _ end: CGPoint) -> Path {
    Path { path in
        path.move(to: start)
        path.addLine(to: end)
    }
}

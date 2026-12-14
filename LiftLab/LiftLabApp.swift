import SwiftUI

@main
struct LiftLabApp: App {
    var body: some Scene {
        WindowGroup { ExperienceView().preferredColorScheme(.dark) }
    }
}

private let ink = Color(red: 0.065, green: 0.05, blue: 0.10)
private let cream = Color(red: 0.97, green: 0.94, blue: 0.85)
private let lilac = Color(red: 0.76, green: 0.65, blue: 1)

struct ExperienceView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage("haptics") private var haptics = true
    @AppStorage("volume") private var volume = 0.35
    @State private var stage = 0
    @State private var model = PulleyModel()
    @State private var sensory = SensoryEngine()
    @State private var settings = false
    @State private var previousDrag: CGFloat = 0
    @State private var completed: Set<String> = []
    @State private var answer: Bool? = nil
    @State private var wrongAnswer = false

    var body: some View {
        GeometryReader { geometry in
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    header
                    if stage == 0 { welcome }
                    else if stage == 1 { experiment }
                    else if stage == 2 { discovery }
                    else { challenge }
                    Spacer(minLength: 16)
                    HStack {
                        Text("LIFTLAB").tracking(4)
                        Spacer()
                        Text("\(stage + 1) / 4")
                    }.font(.caption2.monospaced()).foregroundStyle(cream.opacity(0.45))
                }
                .padding(24)
                .frame(maxWidth: 560, minHeight: geometry.size.height, alignment: .topLeading)
                .frame(maxWidth: .infinity)
            }
        }
        .background(ink.ignoresSafeArea())
        .foregroundStyle(cream)
        .tint(lilac)
        .sheet(isPresented: $settings) { settingsView }
        .onAppear { syncSensory(); sensory.prepare() }
        .onChange(of: volume) { _, _ in syncSensory() }
        .onChange(of: haptics) { _, _ in syncSensory() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { sensory.prepare() } else { sensory.stop() }
        }
    }
    private var header: some View {
        HStack {
            Label("LiftLab", systemImage: "circle.hexagongrid.fill").font(.headline)
            Text("BETA").font(.system(size: 9, weight: .bold, design: .monospaced))
                .padding(5).background(lilac.opacity(0.15), in: Capsule())
            Spacer()
            Button { settings = true } label: { Image(systemName: "slider.horizontal.3").frame(width: 44, height: 44) }
                .accessibilityLabel("Settings")
        }
    }
    private func eyebrow(_ text: String) -> some View {
        Text(text).font(.caption.monospaced()).tracking(3).foregroundStyle(lilac)
    }
    private func title(_ text: String) -> some View {
        Text(text).font(.system(.largeTitle, design: .serif, weight: .medium)).fixedSize(horizontal: false, vertical: true)
    }
    private func action(_ text: String, _ perform: @escaping () -> Void) -> some View {
        Button(action: perform) {
            HStack { Text(text); Spacer(); Image(systemName: "arrow.right") }
                .font(.headline).padding(20).foregroundStyle(ink)
                .background(lilac, in: RoundedRectangle(cornerRadius: 20))
        }.buttonStyle(.plain)
    }
    private var welcome: some View {
        VStack(alignment: .leading, spacing: 24) {
            eyebrow("A SMALL EXPERIMENT IN FORCE")
            title("How would you\nlift this?")
            PulleyScene(model: model, reduceMotion: reduceMotion).frame(height: 285).accessibilityHidden(true)
            Text("Ten kilograms. One rope.\nA different way to feel physics.")
                .font(.title3).foregroundStyle(cream.opacity(0.75))
            action("Enter the lab") { stage = 1; sensory.pulse() }
            Label("Touch · Sound · Haptics", systemImage: "hand.draw")
                .font(.caption).foregroundStyle(cream.opacity(0.5))
        }
    }
    private var experiment: some View {
        VStack(alignment: .leading, spacing: 18) {
            eyebrow("01 / FEEL THE DIFFERENCE")
            title("Less force.\nMore rope.")
            Picker("Pulley arrangement", selection: $model.rig) {
                ForEach(PulleyModel.Rig.allCases) { rig in Text(rig.rawValue).tag(rig) }
            }.pickerStyle(.segmented)
                .onChange(of: model.rig) { _, _ in model.height = 0; previousDrag = 0; sensory.pulse() }
            PulleyScene(model: model, reduceMotion: reduceMotion)
                .frame(height: 280)
                .overlay(alignment: .bottomTrailing) {
                    Text("↓ PULL HERE").font(.caption2.monospaced()).foregroundStyle(lilac).padding(12)
                }
                .contentShape(Rectangle())
                .gesture(DragGesture(minimumDistance: 1).onChanged { value in
                    let delta = value.translation.height - previousDrag
                    previousDrag = value.translation.height
                    pull(Double(delta) / 210)
                }.onEnded { _ in previousDrag = 0 })
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(model.rig.rawValue) pulley. Load height \(model.height.formatted(.number.precision(.fractionLength(2)))) meters")
                .accessibilityHint("Use the Lift load button below, or adjust up and down")
                .accessibilityAdjustableAction { direction in pull(direction == .increment ? 0.2 : -0.2) }
            HStack(spacing: 8) {
                metric("FORCE", String(format: "%.1f", model.force), "N")
                metric("ROPE", String(format: "%.2f", model.rope), "m")
                metric("HEIGHT", String(format: "%.2f", model.height), "m")
            }
            ProgressView(value: model.height).accessibilityLabel("Lift progress")
            Text(model.height >= 1 ? "Lift complete. You felt a \(Int(model.rig.advantage))× mechanical advantage." : "Drag downward to pull the rope. Try both arrangements.")
                .font(.subheadline).foregroundStyle(cream.opacity(0.7))
            HStack {
                Button("Reset lift") { model.height = 0 }
                Spacer()
                Button("Lift load +") { pull(0.2) }.buttonStyle(.bordered)
            }.frame(minHeight: 44)
            action(completed.count == 2 ? "See what you discovered" : "Compare the physics") { stage = 2; sensory.pulse() }
        }
    }
    private func metric(_ label: String, _ value: String, _ unit: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(label).font(.system(size: 10, design: .monospaced)).foregroundStyle(lilac)
            Text(value).font(.system(.title3, design: .rounded, weight: .medium)).monospacedDigit()
            Text(unit).font(.caption).foregroundStyle(cream.opacity(0.5))
        }.frame(maxWidth: .infinity, alignment: .leading).padding(12)
            .background(cream.opacity(0.045), in: RoundedRectangle(cornerRadius: 16))
    }
    private var discovery: some View {
        VStack(alignment: .leading, spacing: 24) {
            eyebrow("02 / THE TRADE-OFF")
            title("Nothing gained.\nEverything exchanged.")
            Text("To lift the same 10 kg load by 1 meter:").foregroundStyle(cream.opacity(0.7))
            comparison("Fixed pulley", force: "98.1 N", rope: "1 m", fraction: 1)
            comparison("Moving pulley", force: "49.1 N", rope: "2 m", fraction: 0.5)
            VStack(alignment: .leading, spacing: 12) {
                Text("SAME WORK. BOTH WAYS.").font(.caption.monospaced()).foregroundStyle(lilac)
                Text("Force × rope distance = 98.1 J").font(.headline)
                Text("Two rope segments support a moving pulley. Each carries half the load. You pull twice as much rope to raise it the same distance.")
            }.padding(20).background(lilac.opacity(0.09), in: RoundedRectangle(cornerRadius: 22))
            Text("An ideal model: friction, pulley mass and rope weight are ignored. Real systems need extra work.")
                .font(.footnote).foregroundStyle(cream.opacity(0.55))
            action("Test your intuition") { stage = 3 }
            Button("Back to the experiment") { stage = 1 }.frame(minHeight: 44)
        }
    }
    private func comparison(_ name: String, force: String, rope: String, fraction: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(name).font(.headline)
            HStack { Text(force + " of force"); Spacer(); Text(rope + " of rope") }.font(.subheadline)
            GeometryReader { g in
                Capsule().fill(cream.opacity(0.08))
                Capsule().fill(lilac).frame(width: g.size.width * fraction)
            }.frame(height: 8).accessibilityHidden(true)
        }.padding(20).background(cream.opacity(0.045), in: RoundedRectangle(cornerRadius: 22))
    }
    private var challenge: some View {
        VStack(alignment: .leading, spacing: 24) {
            eyebrow("03 / YOUR TURN")
            title(answer == true ? "You found\nthe balance." : "Half the force.\nHow much rope?")
            Image(systemName: answer == true ? "checkmark.seal" : "arrow.up.and.down.circle")
                .font(.system(size: 88, weight: .ultraLight)).foregroundStyle(lilac)
                .frame(maxWidth: .infinity).padding(.vertical, 30).accessibilityHidden(true)
            if answer == true {
                Text("Twice the rope. The same energy.").font(.title2)
                Text("A pulley changes how you apply a force. It doesn’t create energy. Take that idea into the world — from cranes to sailing boats.").foregroundStyle(cream.opacity(0.7))
                action("Experiment again") { model = PulleyModel(); stage = 1; completed = []; answer = nil; wrongAnswer = false }
            } else {
                Text("With a moving pulley, you want to lift the load by 1 meter. How far must you pull?")
                action("1 meter") { wrongAnswer = true; sensory.pulse() }
                action("2 meters") { answer = true; sensory.pulse(success: true) }
                if wrongAnswer { Text("Almost. Two rope segments share the load — each must shorten by 1 meter. Try again.").foregroundStyle(lilac).accessibilityAddTraits(.updatesFrequently) }
            }
        }
    }
    private var settingsView: some View {
        NavigationStack {
            Form {
                Section("Feel the experiment") {
                    Toggle("Haptic feedback", isOn: $haptics)
                    LabeledContent("Sound volume") { Slider(value: $volume, in: 0...1).accessibilityLabel("Sound volume") }
                    Button("Try feedback") { sensory.pulse(success: true) }
                    Text("Haptics require a supported iPhone. Sound respects the silent switch. Every cue also has a visual equivalent.").font(.footnote)
                }
                Section("About this beta") {
                    Text("LiftLab · A hands-on exploration of mechanical advantage.")
                    Text("Built with SwiftUI, Core Haptics and AVFoundation. All audio is synthesized locally. No accounts, tracking or network access.")
                    Text("Respects Reduce Motion and supports VoiceOver, Dynamic Type and button-based lifting.")
                }
            }.navigationTitle("Settings").toolbar { Button("Done") { settings = false } }
        }.preferredColorScheme(.dark)
    }
    private func syncSensory() { sensory.volume = Float(volume); sensory.enabled = haptics }
    private func pull(_ distance: Double) {
        let old = model.height
        model.pull(distance)
        guard model.height != old else { return }
        let reached = model.height >= 1 && old < 1
        if reached { completed.insert(model.rig.rawValue) }
        sensory.pulse(success: reached)
    }
}

struct PulleyScene: View {
    let model: PulleyModel
    let reduceMotion: Bool
    var body: some View {
        GeometryReader { g in
            let w = g.size.width
            let top: CGFloat = 42
            let loadY = g.size.height - 42 - CGFloat(model.height) * 112
            let left = w * 0.39
            let right = w * 0.77
            ZStack {
                RoundedRectangle(cornerRadius: 24).fill(Color.white.opacity(0.025))
                Path { p in
                    p.move(to: CGPoint(x: 24, y: 18)); p.addLine(to: CGPoint(x: w - 24, y: 18))
                }.stroke(cream.opacity(0.25), lineWidth: 3)
                Path { p in
                    if model.rig == .fixed {
                        p.move(to: CGPoint(x: left - 23, y: loadY - 24))
                        p.addLine(to: CGPoint(x: left - 23, y: top))
                        p.addQuadCurve(to: CGPoint(x: left + 23, y: top), control: CGPoint(x: left, y: top - 48))
                        p.addLine(to: CGPoint(x: right, y: top + 32))
                        p.addLine(to: CGPoint(x: right, y: 130 + CGFloat(model.rope) * 42))
                    } else {
                        p.move(to: CGPoint(x: left - 23, y: 18))
                        p.addLine(to: CGPoint(x: left - 23, y: loadY - 46))
                        p.addQuadCurve(to: CGPoint(x: left + 23, y: loadY - 46), control: CGPoint(x: left, y: loadY))
                        p.addLine(to: CGPoint(x: right - 23, y: top))
                        p.addQuadCurve(to: CGPoint(x: right + 23, y: top), control: CGPoint(x: right, y: top - 48))
                        p.addLine(to: CGPoint(x: right + 23, y: 100 + CGFloat(model.rope) * 42))
                    }
                }.stroke(lilac, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                wheel.position(x: model.rig == .fixed ? left : right, y: top)
                if model.rig == .moving { wheel.position(x: left, y: loadY - 46) }
                VStack(spacing: 3) {
                    Image(systemName: "arrow.up").font(.caption)
                    Text("10 kg").font(.system(.headline, design: .rounded))
                }.frame(width: 76, height: 62)
                    .background(cream, in: RoundedRectangle(cornerRadius: 14))
                    .foregroundStyle(ink).position(x: left, y: loadY)
                Text("1 m").font(.caption2.monospaced()).foregroundStyle(cream.opacity(0.35))
                    .position(x: 25, y: 100)
                Path { p in p.move(to: CGPoint(x: 25, y: 120)); p.addLine(to: CGPoint(x: 25, y: g.size.height - 35)) }
                    .stroke(cream.opacity(0.15), style: StrokeStyle(lineWidth: 1, dash: [3, 5]))
            }
        }.accessibilityHidden(true)
    }
    private var wheel: some View {
        ZStack {
            Circle().fill(ink).overlay(Circle().stroke(cream.opacity(0.6), lineWidth: 2))
            Image(systemName: "plus").font(.title2.weight(.ultraLight)).foregroundStyle(lilac)
                .rotationEffect(.degrees(reduceMotion ? 0 : model.rope * 260))
            Circle().fill(lilac).frame(width: 7, height: 7)
        }.frame(width: 42, height: 42)
    }
}

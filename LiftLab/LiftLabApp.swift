import SwiftUI
import UIKit

@main
struct LiftLabApp: App {
    var body: some Scene {
        WindowGroup { ExperienceView().preferredColorScheme(.dark) }
    }
}

let midnight = Color(red: 0.027, green: 0.064, blue: 0.10)
let ivory = Color(red: 0.98, green: 0.94, blue: 0.85)
let amber = Color(red: 1, green: 0.73, blue: 0.37)
let seafoam = Color(red: 0.42, green: 0.87, blue: 0.81)

enum Chapter: Int {
    case coast, fixed, moving, beacon
}

struct ExperienceView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage("haptics") private var haptics = true
    @AppStorage("volume") private var volume = 0.35
    @State private var chapter: Chapter = .coast
    @State private var model = PulleyModel()
    @State private var sensory = SensoryEngine()
    @State private var showSettings = false
    @AccessibilityFocusState private var headingFocused: Bool

    private var isLift: Bool { chapter == .fixed || chapter == .moving }
    private var atTop: Bool { model.height >= model.targetHeight }
    private var accent: Color { chapter == .moving ? seafoam : amber }
    private var heading: String {
        switch chapter {
        case .coast: "Light the coast"
        case .fixed: "The keeper’s lift"
        case .moving: "A gentler lift"
        case .beacon: "The light is yours"
        }
    }

    var body: some View {
        GeometryReader { geometry in
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    toolbar
                    hero(height: min(440, max(270, geometry.size.height * 0.49)))
                    narration
                    if chapter == .beacon { comparison }
                    controls
                }
                .padding(.horizontal, 22)
                .padding(.bottom, 22)
                .frame(maxWidth: 560)
                .frame(maxWidth: .infinity)
                .id(chapter)
                .transition(.opacity)
            }
            .defaultScrollAnchor(.top)
        }
        .background(midnight.ignoresSafeArea())
        .foregroundStyle(ivory)
        .tint(accent)
        .sheet(isPresented: $showSettings) { settings }
        .onAppear { syncFeedback(); sensory.prepare() }
        .onChange(of: volume) { _, _ in syncFeedback() }
        .onChange(of: haptics) { _, _ in syncFeedback() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { sensory.prepare() } else { sensory.stop() }
        }
        .task(id: chapter) {
            guard chapter != .coast else { return }
            // Let the new heading enter the accessibility tree before moving focus.
            await Task.yield()
            guard !Task.isCancelled else { return }
            headingFocused = true
        }
    }

    private var toolbar: some View {
        HStack {
            Label("LiftLab", systemImage: "light.beacon.max")
                .font(.subheadline.weight(.semibold))
            Spacer()
            Button("Settings", systemImage: "slider.horizontal.3") { showSettings = true }
                .labelStyle(.iconOnly)
                .frame(minWidth: 44, minHeight: 44)
                .buttonStyle(.glass)
        }
        .padding(.top, 4)
    }

    private func hero(height: CGFloat) -> some View {
        Group {
            if isLift {
                RigFrame(model: model, accent: accent, reduceMotion: reduceMotion, onPull: pull)
                    .accessibilityLabel(chapter == .fixed ? "Fixed pulley" : "Moving pulley")
                    .accessibilityValue("\(Int(model.height * 100)) percent lifted")
                    .accessibilityHint("Adjust to lift or lower the lens. You can also use the button below.")
                    .accessibilityAdjustableAction { direction in
                        switch direction {
                        case .increment: pull(0.25)
                        case .decrement: pull(-0.25)
                        @unknown default: break
                        }
                    }
            } else {
                CoastFrame(lit: chapter == .beacon, reduceMotion: reduceMotion)
                    .accessibilityHidden(true)
            }
        }
        .frame(height: chapter == .beacon ? height * 0.70 : height)
        .clipShape(.rect(cornerRadius: 28))
        .overlay {
            RoundedRectangle(cornerRadius: 28)
                .strokeBorder(ivory.opacity(0.13), lineWidth: 1)
                .allowsHitTesting(false)
        }
    }

    private var narration: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(heading)
                .font(.system(.largeTitle, design: .serif, weight: .medium))
                .accessibilityAddTraits(.isHeader)
                .accessibilityFocused($headingFocused)
            Text(caption)
                .font(.body)
                .foregroundStyle(ivory.opacity(0.75))
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var caption: String {
        switch chapter {
        case .coast:
            "Night is closing in. The lighthouse needs its lens before the next boat reaches the rocks."
        case .fixed:
            atTop ? "One metre up, one metre of rope. The wheel changed the direction of your pull."
                  : "Pull the rope down. The wheel turns and sends the lens up."
        case .moving:
            atTop ? "The lens rose the same metre. Two strands shared the load, and you pulled twice the rope."
                  : "Watch the lower wheel rise with the lens. Two strands now carry its weight."
        case .beacon:
            "You lifted the same lens to the same height. A moving pulley trades force for rope. The ideal work is the same."
        }
    }

    private var controls: some View {
        Group {
            switch chapter {
            case .coast:
                primary("Enter the lighthouse", icon: "arrow.right") { cut(to: .fixed) }
            case .fixed, .moving:
                if atTop {
                    if chapter == .fixed {
                        primary("Try a moving pulley", icon: "arrow.right") { cut(to: .moving) }
                    } else {
                        primary("Light the lantern", icon: "light.beacon.max") { cut(to: .beacon) }
                    }
                } else {
                    Button("Pull a little", systemImage: "arrow.down") { pull(0.25) }
                        .buttonStyle(.glass)
                        .controlSize(.large)
                        .accessibilityHint("Pulls a quarter metre of rope")
                }
            case .beacon:
                Button("Watch the lifts again", systemImage: "arrow.counterclockwise") { cut(to: .coast) }
                    .buttonStyle(.glass)
                    .controlSize(.large)
            }
        }
    }

    private func primary(_ title: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .font(.headline)
                .frame(maxWidth: .infinity, minHeight: 26)
        }
        .buttonStyle(.glassProminent)
        .tint(accent)
        .foregroundStyle(midnight)
        .controlSize(.large)
    }

    private var comparison: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Two lifts, one metre each").font(.headline).accessibilityAddTraits(.isHeader)
            Text("Rope pulled").font(.caption).foregroundStyle(ivory.opacity(0.7))
            ribbon(.fixed, color: amber)
            ribbon(.moving, color: seafoam)
            Text("≈98 joules each in an ideal system. Friction and the weight of the equipment add work in a real lift.")
                .font(.footnote)
                .foregroundStyle(ivory.opacity(0.69))
        }
        .padding(16)
        .background(ivory.opacity(0.06), in: .rect(cornerRadius: 20))
    }

    private func ribbon(_ rig: PulleyModel.Rig, color: Color) -> some View {
        var lift = PulleyModel(rig: rig)
        lift.pull(2)
        return VStack(alignment: .leading, spacing: 6) {
            Text("\(rig.rawValue) · \(lift.rope.formatted(.number)) m · ≈\(Int(lift.force.rounded())) N")
                .font(.subheadline.monospacedDigit())
            GeometryReader { proxy in
                Capsule().fill(color).frame(width: proxy.size.width * lift.rope / 2)
            }
            .frame(height: 4)
            .accessibilityHidden(true)
        }
    }

    private var settings: some View {
        NavigationStack {
            Form {
                Section("Sound and touch") {
                    Toggle("Haptic feedback", isOn: $haptics)
                    LabeledContent("Sound volume") {
                        Slider(value: $volume, in: 0...1).accessibilityLabel("Sound volume")
                    }
                    Text("The story works silently. Each sound or vibration follows a change you can see.")
                        .font(.footnote)
                }
                Section("The model") {
                    Text("The lens weighs 10 kg and rises 1 m. The model assumes a light, frictionless pulley and rope.")
                }
            }
            .navigationTitle("Settings")
            .toolbar { Button("Done") { showSettings = false } }
        }
    }

    private func syncFeedback() {
        sensory.enabled = haptics
        sensory.volume = Float(volume)
    }

    private func pull(_ distance: Double) {
        let oldRope = model.rope
        let wasAtTop = atTop
        model.pull(distance)
        guard model.rope != oldRope else { return }
        if atTop && !wasAtTop {
            sensory.pulse(success: true)
            if UIAccessibility.isVoiceOverRunning {
                UIAccessibility.post(notification: .announcement, argument: "The lens reached the top.")
            }
        } else if Int(model.rope * 12) != Int(oldRope * 12) {
            sensory.pulse(strength: model.rig == .fixed ? 0.53 : 0.27)
        }
    }

    private func cut(to next: Chapter) {
        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.42)) {
            model = PulleyModel(rig: next == .moving ? .moving : .fixed)
            chapter = next
        }
        if next == .beacon { sensory.pulse(success: true) }
    }
}

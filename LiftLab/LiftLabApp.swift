import AVFoundation
import Combine
import SwiftUI

@main
struct LiftLabApp: App {
    var body: some Scene {
        WindowGroup {
            ProjectionView()
                .preferredColorScheme(.dark)
        }
    }
}

private struct ProjectionView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.dynamicTypeSize) private var typeSize
    @AppStorage("projectionLanguage") private var languageCode = Language.spanish.rawValue
    @AppStorage("projectionMuted") private var muted = false
    @AppStorage("liftSoundEffects") private var effects = true
    @AppStorage("projectionHaptics") private var haptics = true
    @State private var playback = Playback()
    @State private var showingOptions = false

    private let ticks = Timer.publish(every: 1.0 / 30, on: .main, in: .common).autoconnect()
    private var language: Language {
        #if SSC_ENGLISH_ONLY
        .english
        #else
        Language(rawValue: languageCode) ?? .spanish
        #endif
    }

    var body: some View {
        GeometryReader { proxy in
            let wide = proxy.size.width > proxy.size.height && !typeSize.isAccessibilitySize
            VStack(spacing: 0) {
                header
                if typeSize.isAccessibilitySize {
                    ScrollView {
                        stage.frame(height: max(215, proxy.size.height * 0.41))
                        words
                    }
                } else if wide {
                    HStack(spacing: 24) {
                        stage.frame(maxWidth: proxy.size.width * 0.57)
                        words.frame(maxWidth: .infinity, alignment: .leading)
                    }
                } else {
                    stage
                    words
                }
                controls
            }
            .padding(.horizontal, wide ? 28 : 23)
            .padding(.bottom, 8)
        }
        .background(.black)
        .foregroundStyle(.white)
        .statusBarHidden()
        .onAppear {
            playback.configure(music: false, effects: false, haptics: false)
            switch UserDefaults.standard.integer(forKey: "liftreview") {
            case 1:
                playback.begin(side: .fixed)
                playback.pull(0.5, interval: 0.4)
                playback.release()
            case 2:
                playback.step(1)
                playback.advance(reduceMotion: true)
                playback.step(2)
                playback.advance(reduceMotion: true)
                playback.begin(side: .fixed)
                playback.pull(1.5, interval: 0.4)
                playback.release()
            default: break
            }
        }
        .onReceive(ticks) { _ in playback.tick(reduceMotion: reduceMotion) }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active && !showingOptions { playback.resume() }
            else { playback.pause() }
        }
        .onReceive(NotificationCenter.default.publisher(for: AVAudioSession.didBecomeInactiveNotification)) { _ in
            playback.pause()
        }
        .onReceive(NotificationCenter.default.publisher(for: AVAudioSession.resumptionRecommendationNotification)) { _ in
            if scenePhase == .active && !showingOptions { playback.resume() }
        }
        .onChange(of: muted) { _, _ in configureSound() }
        .onChange(of: effects) { _, _ in configureSound() }
        .onChange(of: haptics) { _, _ in configureSound() }
        .sheet(isPresented: $showingOptions, onDismiss: resumeIfActive) { options }
    }

    private var header: some View {
        HStack {
            Text("LiftLab")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white.opacity(0.82))
            Spacer()
            Button(language.text("Opciones", "Options"), systemImage: "ellipsis") {
                playback.pause()
                showingOptions = true
            }
            .labelStyle(.iconOnly)
            .frame(width: 44, height: 44)
            .buttonStyle(.plain)
        }
    }

    private var stage: some View {
        StagePanel(playback: playback, language: language, reduceMotion: reduceMotion)
    }

    private var words: some View {
        LiftNarration(run: playback.run, language: language)
            .padding(.bottom, 14)
    }

    private var controls: some View {
        Group {
            if !playback.pullingEnabled {
                Button {
                    playback.advance(reduceMotion: reduceMotion)
                } label: {
                    Label(action, systemImage: playback.shot == .finish ? "arrow.counterclockwise" : "arrow.right")
                        .font(.headline)
                        .frame(maxWidth: .infinity, minHeight: 27)
                }
                .buttonStyle(.glassProminent)
                .tint(.white)
                .foregroundStyle(.black)
                .controlSize(.large)
            }
        }
        .frame(minHeight: 48)
    }

    private var action: String {
        switch playback.shot {
        case .fixed: language.text("Cambiar de polea", "Switch pulleys")
        case .moving: language.text("Ponerlas juntas", "Compare side by side")
        case .parallel: language.text("Ver el resultado", "See the result")
        case .finish: language.text("Volver al inicio", "Back to the beginning")
        }
    }

    private var options: some View {
        NavigationStack {
            Form {
                #if !SSC_ENGLISH_ONLY
                Picker(language.text("Idioma", "Language"), selection: $languageCode) {
                    Text("Español").tag(Language.spanish.rawValue)
                    Text("English").tag(Language.english.rawValue)
                }
                #endif
                Toggle(language.text("Música", "Music"),
                       isOn: Binding(get: { !muted }, set: { muted = !$0 }))
                Toggle(language.text("Sonido de la cuerda", "Rope sound"), isOn: $effects)
                Toggle(language.text("Vibración suave", "Soft haptics"), isOn: $haptics)
            }
            .navigationTitle(language.text("Opciones", "Options"))
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(language.text("Cerrar", "Done")) { showingOptions = false }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private func configureSound() {
        playback.configure(music: !muted, effects: effects, haptics: haptics)
    }

    private func resumeIfActive() {
        if scenePhase == .active { playback.resume() }
    }
}

private struct StagePanel: View {
    let playback: Playback
    let language: Language
    let reduceMotion: Bool

    var body: some View {
        GeometryReader { proxy in
            let size: CGSize = proxy.size
            let aspect: CGFloat = size.width / max(size.height, 1)
            PulleyStage(
                frame: playback.frame, reduceMotion: reduceMotion, aspect: aspect,
                onGrab: playback.begin, onPull: playback.pull, onRelease: playback.release
            )
        }
        .clipped()
        .accessibilityElement(children: .ignore)
        .accessibilityHidden(!playback.pullingEnabled)
        .accessibilityLabel(language.text("Cuerda", "Rope"))
        .accessibilityValue(playback.run.rope.formatted(.number.precision(.fractionLength(2))) + " m")
        .accessibilityHint(language.text("Ajusta para tirar o devolver cuerda.", "Adjust to pull or return rope."))
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: playback.step(0.25)
            case .decrement: playback.step(-0.25)
            @unknown default: break
            }
        }
    }
}

private struct LiftNarration: View {
    let run: LiftRun
    let language: Language

    private var amber: Color { Color(red: 1, green: 0.69, blue: 0.36) }
    private var cyan: Color { Color(red: 0.46, green: 0.90, blue: 1) }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if run.shot.canPull { readout }
            Text(title)
                .font(.system(.title, design: .serif, weight: .medium))
                .accessibilityAddTraits(.isHeader)
                .fixedSize(horizontal: false, vertical: true)
            Text(caption)
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.77))
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, minHeight: 116, alignment: .bottomLeading)
    }

    private var readout: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 14) { measurements }
            VStack(alignment: .leading, spacing: 5) { measurements }
        }
        .font(.caption.monospacedDigit())
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder private var measurements: some View {
        Text(language.text("Cuerda", "Rope") + " " + metres(run.rope))
            .foregroundStyle(.white.opacity(0.85))
        switch run.shot {
        case .parallel:
            Text(language.text("Fija", "Fixed") + " " + metres(run.fixed.height)).foregroundStyle(amber)
            Text(language.text("Móvil", "Moving") + " " + metres(run.moving.height)).foregroundStyle(cyan)
        case .fixed, .moving:
            let model = run.shot == .fixed ? run.fixed : run.moving
            Text(language.text("Altura", "Height") + " " + metres(model.height))
                .foregroundStyle(run.shot == .fixed ? amber : cyan)
            Text(language.text("Fuerza", "Force") + " ≈\(Int(model.force.rounded())) N")
                .foregroundStyle(.white.opacity(0.74))
        case .finish:
            EmptyView()
        }
    }

    private func metres(_ value: Double) -> String {
        let locale = Locale(identifier: language.rawValue)
        return value.formatted(.number.precision(.fractionLength(2)).locale(locale)) + " m"
    }

    private var title: String {
        switch run.shot {
        case .fixed: language.text("Polea fija", "Fixed pulley")
        case .moving: language.text("Polea móvil", "Moving pulley")
        case .parallel: language.text("Un tirón, dos alturas", "One pull, two heights")
        case .finish: language.text("La fuerza cambia.\nEl trabajo se conserva.", "Force changes.\nWork stays the same.")
        }
    }

    private var caption: String {
        switch run.shot {
        case .fixed:
            if run.complete {
                language.text("Bajaste 1 m de cuerda. La carga subió 1 m.", "You pulled 1 m of rope. The load rose 1 m.")
            } else {
                language.text("Agarra el cabo ámbar y tira hacia abajo. La rueda gira en su sitio.",
                              "Grab the amber rope and pull down. The wheel turns in place.")
            }
        case .moving:
            if run.complete {
                language.text("Dos tramos reparten la carga. Tiraste de 2 m de cuerda con la mitad de fuerza.",
                              "Two strands share the load. You pulled 2 m of rope with half the force.")
            } else {
                language.text("Tira del cabo azul. Ahora la rueda inferior sube junto a la carga.",
                              "Pull the blue rope. Now the lower wheel rises with the load.")
            }
        case .parallel:
            if run.complete {
                language.text("Las dos llegaron a 1 m. La móvil necesitó el doble de cuerda.",
                              "Both reached 1 m. The moving pulley needed twice the rope.")
            } else if run.rope >= 1 {
                language.text("La fija ya llegó. Tira del cabo azul para que la móvil la alcance.",
                              "The fixed pulley has arrived. Pull the blue rope so the moving pulley can catch up.")
            } else {
                language.text("Tira de un cabo. Las dos reciben el mismo recorrido hasta que la primera llega al tope.",
                              "Pull either end. Both get the same length of rope until the first reaches its stop.")
            }
        case .finish:
            language.text("98 N × 1 m o 49 N × 2 m: unos 98 J en ambos casos. En una polea real, el rozamiento añade trabajo.",
                          "98 N × 1 m or 49 N × 2 m: about 98 J either way. In a real pulley, friction adds work.")
        }
    }
}

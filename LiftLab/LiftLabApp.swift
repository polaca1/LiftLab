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
                playback.advance(reduceMotion: true)
                playback.step(0.5)
            case 2:
                playback.advance(reduceMotion: true)
                playback.step(1)
                playback.advance(reduceMotion: true)
                playback.step(2)
                playback.advance(reduceMotion: true)
                playback.step(1)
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
            if playback.pullingEnabled {
                Button(language.text("Tirar 25 cm", "Pull 25 cm"), systemImage: "arrow.down") { playback.step(0.25) }
                    .buttonStyle(.glass)
                    .frame(minHeight: 44)
                    .frame(maxWidth: .infinity, alignment: .leading)
            } else {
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
        case .opening: language.text("Empezar", "Begin")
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
            ZStack(alignment: .trailing) {
                PulleyStage(frame: playback.frame, reduceMotion: reduceMotion, aspect: aspect)
                    .accessibilityHidden(true)
                    .allowsHitTesting(false)
                if playback.pullingEnabled {
                    PullRail(playback: playback, language: language, height: size.height)
                        .id(playback.shot)
                }
            }
        }
        .clipped()
    }
}

private struct PullRail: View {
    let playback: Playback
    let language: Language
    let height: CGFloat
    @GestureState private var held = false
    @State private var lastTranslation: CGFloat = 0
    @State private var lastTime: Date?

    var body: some View {
        let span: CGFloat = max(56, min(height * 0.43, 220))
        let fraction: Double = playback.run.rope / max(1, playback.run.target)
        ZStack(alignment: .top) {
            Capsule()
                .fill(.white.opacity(0.22))
                .frame(width: 1, height: span)
                .padding(.top, 21)
            Image(systemName: "arrow.down")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(held ? .black : .white)
                .frame(width: 42, height: 42)
                .background(held ? Color.white : Color(white: 0.14), in: .circle)
                .overlay { Circle().strokeBorder(.white.opacity(0.30), lineWidth: 1) }
                .offset(y: span * fraction)
        }
        .frame(width: 65, height: span + 42, alignment: .top)
        .contentShape(Rectangle())
        .gesture(pullGesture)
        .onChange(of: held) { _, value in
            if !value { reset() }
        }
        .onDisappear(perform: reset)
        .accessibilityElement(children: .ignore)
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

    private var pullGesture: some Gesture {
        DragGesture(minimumDistance: 1)
            .updating($held) { _, held, _ in held = true }
            .onChanged(process)
            .onEnded { _ in reset() }
    }

    private func process(_ drag: DragGesture.Value) {
        let length = max(120, min(height * 0.41, 202))
        let delta = Double((drag.translation.height - lastTranslation) / length)
        let interval = lastTime.map { drag.time.timeIntervalSince($0) } ?? 1.0 / 30
        lastTranslation = drag.translation.height
        lastTime = drag.time
        playback.pull(delta, interval: interval)
    }

    private func reset() {
        lastTranslation = 0
        lastTime = nil
        playback.release()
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
                .font(.system(run.shot == .opening ? .largeTitle : .title, design: .serif, weight: .medium))
                .accessibilityAddTraits(.isHeader)
                .fixedSize(horizontal: false, vertical: true)
            Text(caption)
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.77))
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, minHeight: 116, alignment: .bottomLeading)
    }

    @ViewBuilder private var readout: some View {
        if run.shot == .parallel {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 15) { heights }
                VStack(alignment: .leading, spacing: 4) { heights }
            }
            .font(.caption.monospacedDigit())
        } else {
            let force = run.shot == .fixed ? run.fixed.force : run.moving.force
            Text("\(metres(run.rope))  ·  ≈\(Int(force.rounded())) N")
                .font(.footnote.monospacedDigit())
                .foregroundStyle(run.shot == .fixed ? amber : cyan)
        }
    }

    @ViewBuilder private var heights: some View {
        Text(language.text("Fija", "Fixed") + " " + metres(run.fixed.height)).foregroundStyle(amber)
        Text(language.text("Móvil", "Moving") + " " + metres(run.moving.height)).foregroundStyle(cyan)
    }

    private func metres(_ value: Double) -> String {
        let locale = Locale(identifier: language.rawValue)
        return value.formatted(.number.precision(.fractionLength(2)).locale(locale)) + " m"
    }

    private var title: String {
        switch run.shot {
        case .opening: language.text("El peso de levantar", "The weight of lifting")
        case .fixed: language.text("Polea fija", "Fixed pulley")
        case .moving: language.text("Polea móvil", "Moving pulley")
        case .parallel: language.text("Un tirón, dos alturas", "One pull, two heights")
        case .finish: language.text("La fuerza cambia.\nEl trabajo se conserva.", "Force changes.\nWork stays the same.")
        }
    }

    private var caption: String {
        switch run.shot {
        case .opening:
            language.text("La misma carga, dos maneras de subirla. El ritmo lo marcas tú.",
                          "The same load, two ways to lift it. You set the pace.")
        case .fixed:
            if run.complete {
                language.text("Bajaste 1 m de cuerda. La carga subió 1 m.", "You pulled 1 m of rope. The load rose 1 m.")
            } else {
                language.text("Desliza la flecha hacia abajo. La rueda gira en su sitio.",
                              "Drag the arrow down. The wheel turns in place.")
            }
        case .moving:
            if run.complete {
                language.text("Dos tramos reparten la carga. Tiraste de 2 m de cuerda con la mitad de fuerza.",
                              "Two strands share the load. You pulled 2 m of rope with half the force.")
            } else {
                language.text("Tira otra vez. Ahora la rueda inferior sube junto a la carga.",
                              "Pull again. Now the lower wheel rises with the load.")
            }
        case .parallel:
            if run.complete {
                language.text("Las dos llegaron a 1 m. La móvil necesitó el doble de cuerda.",
                              "Both reached 1 m. The moving pulley needed twice the rope.")
            } else if run.rope >= 1 {
                language.text("La fija ya llegó. Sigue tirando para que la móvil la alcance.",
                              "The fixed pulley has arrived. Keep pulling so the moving pulley can catch up.")
            } else {
                language.text("La misma distancia de cuerda entra en ambos mecanismos. Mira cuál llega primero.",
                              "The same length of rope goes through both mechanisms. See which arrives first.")
            }
        case .finish:
            language.text("98 N × 1 m o 49 N × 2 m: unos 98 J en ambos casos. En una polea real, el rozamiento añade trabajo.",
                          "98 N × 1 m or 49 N × 2 m: about 98 J either way. In a real pulley, friction adds work.")
        }
    }
}

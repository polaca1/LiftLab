import Combine
import AVFoundation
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
    @AppStorage("projectionHaptics") private var haptics = true
    @State private var playback = Playback()
    @State private var showingOptions = false
    @State private var resumeAfterOptions = false
    @State private var hapticCue = 0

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
                        stage.frame(height: max(210, proxy.size.height * 0.41))
                        words
                    }
                } else if wide {
                    HStack(spacing: 24) {
                        stage.frame(maxWidth: proxy.size.width * 0.54)
                        words.frame(maxWidth: .infinity, alignment: .leading)
                    }
                } else {
                    stage
                    words
                }
                Transport(playback: playback, language: language, muted: muted)
            }
            .padding(.horizontal, wide ? 28 : 23)
            .padding(.bottom, 6)
        }
        .background(.black)
        .foregroundStyle(.white)
        .statusBarHidden()
        .onAppear {
            let time = UserDefaults.standard.double(forKey: "liftrender")
            playback.seek(to: time)
        }
        .onReceive(ticks) { _ in
            if playback.running { playback.sample() }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase != .active { playback.pause() }
        }
        .onReceive(NotificationCenter.default.publisher(for: AVAudioSession.didBecomeInactiveNotification)) { _ in
            playback.pause()
        }
        .onChange(of: playback.currentShot) { old, new in
            guard haptics, playback.running, new.rawValue == old.rawValue + 1 else { return }
            if new == .fixedReveal || new == .movingReveal || new == .finish { hapticCue += 1 }
        }
        .sensoryFeedback(.selection, trigger: hapticCue)
        .onChange(of: muted) { _, value in playback.mute(value) }
        .onChange(of: showingOptions) { _, shown in
            if !shown && resumeAfterOptions {
                resumeAfterOptions = false
                playback.play(muted: muted)
            }
        }
        .sheet(isPresented: $showingOptions) { options }
    }

    private var header: some View {
        HStack {
            Text("LiftLab")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white.opacity(0.82))
            Spacer()
            Button(language.text("Opciones", "Options"), systemImage: "ellipsis") {
                resumeAfterOptions = playback.running
                playback.pause()
                showingOptions = true
            }
            .labelStyle(.iconOnly)
            .frame(width: 44, height: 44)
            .buttonStyle(.plain)
        }
    }

    private var stage: some View {
        StagePanel(playback: playback, reduceMotion: reduceMotion)
    }

    private var words: some View {
        ShotWords(shot: playback.currentShot, secondCaption: playback.secondCaption, language: language)
            .padding(.bottom, 14)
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
}

private struct StagePanel: View {
    let playback: Playback
    let reduceMotion: Bool

    var body: some View {
        GeometryReader { proxy in
            let size: CGSize = proxy.size
            let aspect: CGFloat = size.width / max(size.height, 1)
            let frame = ProjectionFrame(second: playback.position)
            let shade = reduceMotion ? 0 : frame.cutShade
            PulleyStage(frame: frame, reduceMotion: reduceMotion, aspect: aspect)
                .overlay { Color.black.opacity(shade).allowsHitTesting(false) }
        }
        .clipped()
        .accessibilityHidden(true)
    }
}

private struct ShotWords: View {
    let shot: Shot
    let secondCaption: Bool
    let language: Language

    private var amber: Color { Color(red: 1, green: 0.69, blue: 0.36) }
    private var cyan: Color { Color(red: 0.46, green: 0.90, blue: 1) }

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            if shot == .fixedReveal || shot == .movingReveal || shot == .parallel {
                numbers
            }
            Text(shot.title(language))
                .font(.system(shot == .opening ? .largeTitle : .title, design: .serif, weight: .medium))
                .accessibilityAddTraits(.isHeader)
                .fixedSize(horizontal: false, vertical: true)
            Text(shot.caption(language, second: secondCaption ? shot.end : shot.start))
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.76))
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, minHeight: 121, alignment: .bottomLeading)
        .accessibilityElement(children: .contain)
    }

    private var numbers: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 13) { readings }
            VStack(alignment: .leading, spacing: 4) { readings }
        }
        .font(.callout.monospacedDigit().weight(.medium))
    }

    @ViewBuilder private var readings: some View {
        if shot != .movingReveal { Text("≈98 N  ·  1 m").foregroundStyle(amber) }
        if shot != .fixedReveal { Text("≈49 N  ·  2 m").foregroundStyle(cyan) }
    }
}

private struct Transport: View {
    let playback: Playback
    let language: Language
    let muted: Bool
    @State private var resumeAfterScrub = false

    private var playbackLabel: String {
        if playback.hasEnded { return language.text("Volver a ver", "Watch again") }
        if playback.running { return language.text("Pausar", "Pause") }
        return language.text("Reproducir", "Play")
    }

    var body: some View {
        if !playback.playing {
            Button {
                playback.play(muted: muted)
            } label: {
                Label(language.text("Ver presentación", "Watch presentation"), systemImage: "play.fill")
                    .font(.headline)
                    .frame(maxWidth: .infinity, minHeight: 27)
            }
            .buttonStyle(.glassProminent)
            .tint(.white)
            .foregroundStyle(.black)
            .controlSize(.large)
        } else {
            HStack(spacing: 10) {
                Button(playbackLabel, systemImage: playback.hasEnded ? "arrow.counterclockwise" :
                       (playback.running ? "pause.fill" : "play.fill")) {
                    if playback.running { playback.pause() } else { playback.play(muted: muted) }
                }
                .labelStyle(.iconOnly)
                .frame(width: 44, height: 44)
                .buttonStyle(.plain)

                Slider(value: Binding(get: { playback.position }, set: { playback.seek(to: $0) }),
                       in: 0...Shot.duration, onEditingChanged: scrub)
                    .tint(.white)
                    .frame(minHeight: 44)
                    .accessibilityLabel(language.text("Posición en la presentación", "Presentation position"))
                    .accessibilityValue(clockLabel)
                Text(clockLabel)
                    .monospacedDigit()
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.69))
                    .accessibilityHidden(true)
            }
        }
    }

    private var clockLabel: String {
        let seconds = Int(playback.position)
        return String(format: "%d:%02d / 3:00", seconds / 60, seconds % 60)
    }

    private func scrub(_ editing: Bool) {
        if editing {
            resumeAfterScrub = playback.running
            playback.pause()
        } else if resumeAfterScrub && !playback.hasEnded {
            playback.play(muted: muted)
        }
    }
}

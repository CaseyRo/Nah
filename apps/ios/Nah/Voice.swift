import AVFoundation
import Speech
import SwiftUI

/// A recorded voice moment: the m4a, its length and what was said (nil when the phone could not write it down).
struct Take: Equatable {
    let url: URL
    let seconds: Int
    let transcript: String?
}

/// A take's length in whole seconds, rounded up and never past the cap.
nonisolated func voiceSeconds(_ s: Double) -> Int { min(max(Int(s.rounded(.up)), 1), Limit.voice) }
nonisolated func voiceCapReached(_ s: Double) -> Bool { s >= Double(Limit.voice) }

/// What the recogniser has said so far: final words stay, the volatile tail is replaced by the next result.
nonisolated struct Heard: Equatable {
    private(set) var final = ""
    private(set) var tail = ""

    mutating func hear(_ text: String, isFinal: Bool) {
        if isFinal { final += text; tail = "" } else { tail = text }
    }

    /// What the moment is sealed with: the final words only, never the tail.
    var sealed: String? {
        let s = final.trimmingCharacters(in: .whitespacesAndNewlines)
        return s.isEmpty ? nil : s
    }
}

/// The audio thread's side of a take: one tap feeds the m4a file, the recogniser and the level meter.
nonisolated final class TakeWriter: @unchecked Sendable {
    private var file: AVAudioFile?
    private let converter: AnalyzerInputConverter?
    private let input: AsyncStream<AnalyzerInput>.Continuation?
    private let rate: Double
    private let onLevel: @Sendable (Float, Double) -> Void
    private var frames: Int64 = 0

    init(url: URL, format: AVAudioFormat, converter: AnalyzerInputConverter?, input: AsyncStream<AnalyzerInput>.Continuation?,
         onLevel: @escaping @Sendable (Float, Double) -> Void) throws {
        file = try AVAudioFile(forWriting: url, settings: [AVFormatIDKey: kAudioFormatMPEG4AAC, AVSampleRateKey: format.sampleRate,
                                                           AVNumberOfChannelsKey: format.channelCount, AVEncoderBitRateKey: 64_000])
        (self.converter, self.input, rate, self.onLevel) = (converter, input, format.sampleRate, onLevel)
    }

    /// Built here, not in the recorder, so the closure is not bound to the main actor the audio thread is not on.
    var tap: @Sendable (AVReadOnlyAudioPCMBuffer, AVAudioTime) -> Void { { [self] buffer, _ in write(AVAudioPCMBuffer(copying: buffer)) } }

    private func write(_ buffer: AVAudioPCMBuffer) {
        guard let file, frames < Int64(rate) * Int64(Limit.voice) else { return }  // shortcut: the file may run one buffer past 60 s
        try? file.write(from: buffer)
        for i in (try? converter?.convert(buffer, at: nil)) ?? [] { input?.yield(i) }
        frames += Int64(buffer.frameLength)
        var sum: Float = 0
        if let x = buffer.floatChannelData?[0] { for i in 0..<Int(buffer.frameLength) { sum += x[i] * x[i] } }
        let db = 20 * log10(max((sum / Float(max(buffer.frameLength, 1))).squareRoot(), 1e-6))
        onLevel(min(max((db + 50) / 50, 0.1), 1), Double(frames) / rate)
    }

    func close() {
        for i in (try? converter?.flush()) ?? [] { input?.yield(i) }
        input?.finish()
        file = nil  // closing the file is what finishes the m4a
    }
}

/// Records one voice moment, up to the cap. The words are made while recording by Apple's on-device recogniser; audio never leaves the phone.
/// Without it (no speech permission, no on-device language, no assets) the take simply has no transcript.
@Observable final class VoiceRecorder {
    enum Phase { case idle, starting, recording, finishing, taken }
    enum Trouble { case denied, failed }

    private(set) var phase = Phase.idle
    private(set) var elapsed = 0.0
    /// Loudness 0 to 1 every quarter second.
    private(set) var levels: [Float] = []
    private(set) var heard = Heard()
    /// False once it is known this take gets no words, so the sheet leaves their place out.
    private(set) var transcribes = true
    private(set) var trouble: Trouble?
    private(set) var take: Take?

    @ObservationIgnored private var engine: AVAudioEngine?
    @ObservationIgnored private var writer: TakeWriter?
    @ObservationIgnored private var analyzer: SpeechAnalyzer?
    @ObservationIgnored private var results: Task<Void, Never>?
    @ObservationIgnored private var url: URL?
    @ObservationIgnored private var demo: Task<Void, Never>?
    /// The recorder has the audio session, so other apps' audio is held back.
    @ObservationIgnored private(set) var holdsAudio = false
    /// Counts the drops: a start that waited through one is no longer wanted.
    @ObservationIgnored private var drops = 0
    // The start's steps, replaced by unit tests: the simulator has no microphone.
    @ObservationIgnored var askMicrophone: () async -> Bool = { await AVAudioApplication.requestRecordPermission() }
    @ObservationIgnored var makeWords: () async throws -> Words? = VoiceRecorder.words
    @ObservationIgnored var openMicrophone: ((Words?, URL) throws -> Void)?

    /// The on-device recogniser, running and waiting for audio.
    struct Words {
        let transcriber: SpeechTranscriber
        let analyzer: SpeechAnalyzer
        let converter: AnalyzerInputConverter
        let input: AsyncStream<AnalyzerInput>.Continuation
    }

    #if DEBUG
    /// `-demoVoice YES`: "recording" plays out from a bundled clip with its transcript word by word. The simulator's microphone does not work in tests.
    static let demoClip = "voice-sam"
    static let demoSeconds = 18.0
    static let demoWords = "Listen. That's him. Same branch every morning.".split(separator: " ").map(String.init)
    private let demoOn = UserDefaults.standard.bool(forKey: "demoVoice")
    #else
    private let demoOn = false
    #endif

    /// Everything that waits comes first; the session and microphone open in one step at the end, only if the start is still wanted.
    func start() async {
        guard phase == .idle else { return }
        trouble = nil
        if demoOn { return runDemo() }
        phase = .starting
        let mine = drops
        let allowed = await askMicrophone()
        guard mine == drops else { return }
        guard allowed else { (phase, trouble) = (.idle, .denied); return }
        do {
            let words = try await makeWords()
            guard mine == drops else { await words?.analyzer.cancelAndFinishNow(); return }
            (analyzer, transcribes) = (words?.analyzer, words != nil)
            let url = FileManager.default.temporaryDirectory.appendingPathComponent("take-\(UUID().uuidString).m4a")
            self.url = url
            try (openMicrophone ?? record)(words, url)
            phase = .recording
        } catch {
            guard mine == drops else { return }
            await tearDown()
            trouble = .failed
        }
    }

    private static func words() async throws -> Words? {
        guard await speechAllowed(), let transcriber = await transcriber(),
              let format = await SpeechAnalyzer.bestAvailableAudioFormat(compatibleWith: [transcriber]) else { return nil }
        let (sequence, input) = AsyncStream.makeStream(of: AnalyzerInput.self)
        let analyzer = SpeechAnalyzer(modules: [transcriber])
        try await analyzer.start(inputSequence: sequence)
        return Words(transcriber: transcriber, analyzer: analyzer, converter: AnalyzerInputConverter(analyzerFormat: format), input: input)
    }

    private func record(_ words: Words?, to url: URL) throws {
        try takeAudio()
        let engine = AVAudioEngine()
        self.engine = engine
        let format = engine.inputNode.outputFormat(forBus: 0)
        let writer = try TakeWriter(url: url, format: format, converter: words?.converter, input: words?.input) { [weak self] level, t in
            Task { @MainActor in self?.ingest(level: level, at: t) }
        }
        self.writer = writer
        try engine.inputNode.installAudioTap(onBus: 0, bufferSize: 2400, format: format, tapProvider: writer.tap)
        try engine.start()
        guard let transcriber = words?.transcriber else { return }
        results = Task { [weak self] in
            do { for try await r in transcriber.results { self?.heard.hear(String(r.text.characters), isFinal: r.isFinal) } } catch {}
        }
    }

    func takeAudio() throws {
        try AVAudioSession.sharedInstance().setCategory(.playAndRecord, options: [.defaultToSpeaker])
        try AVAudioSession.sharedInstance().setActive(true)
        holdsAudio = true
    }

    /// HIG playing-audio: other apps are told they can resume. Only by a recorder that took the session.
    private func giveBackAudio() {
        if holdsAudio {
            holdsAudio = false
            try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        }
        try? AVAudioSession.sharedInstance().setCategory(.playback)
    }

    func stop() async {
        guard phase == .recording else { return }
        phase = .finishing
        // Stopped before any sound arrived: the file would not play, so there is no take.
        guard elapsed > 0 else { await tearDown(); trouble = .failed; return }
        demo?.cancel()
        if demoOn { heard.hear(heard.tail, isFinal: true) }  // the recogniser's finish does this for the real one
        engine?.stop(); engine?.inputNode.removeTap(onBus: 0)
        writer?.close()
        giveBackAudio()
        if let analyzer {
            try? await analyzer.finalizeAndFinishThroughEndOfInput()  // the tail becomes final words
            await results?.value
        }
        (engine, writer, analyzer, results) = (nil, nil, nil, nil)
        guard let url else { return }
        take = Take(url: url, seconds: voiceSeconds(elapsed), transcript: heard.sealed)
        phase = .taken
    }

    /// Drops the recording or the take and starts clean: "Record again", and leaving the sheet.
    func reset() async {
        await tearDown()
        take = nil
        trouble = nil
    }

    private func tearDown() async {
        drops += 1
        demo?.cancel(); results?.cancel()
        engine?.stop(); engine?.inputNode.removeTap(onBus: 0)
        writer?.close()
        await analyzer?.cancelAndFinishNow()
        (engine, writer, analyzer, results, demo) = (nil, nil, nil, nil, nil)
        if let url, url.path.hasPrefix(FileManager.default.temporaryDirectory.path) { try? FileManager.default.removeItem(at: url) }
        (url, phase, elapsed, levels, heard, transcribes) = (nil, .idle, 0, [], Heard(), true)
        giveBackAudio()
    }

    func ingest(level: Float, at t: Double) {
        guard phase == .recording else { return }
        elapsed = t
        let slot = min(Int(t * 4), Limit.voice * 4 - 1)
        while levels.count <= slot { levels.append(0) }
        levels[slot] = max(levels[slot], level)
        if voiceCapReached(t) { Task { await stop() } }
    }

    /// Nonisolated: the answer comes in on a background queue, where a closure bound to the main actor traps.
    nonisolated static func speechAllowed() async -> Bool {
        await withCheckedContinuation { c in SFSpeechRecognizer.requestAuthorization { c.resume(returning: $0 == .authorized) } }
    }

    /// The on-device transcriber for this phone's language, its assets installed; nil when there is none.
    /// shortcut: the first take in a new language waits for the download before it starts, upgrade by starting the recording and the download together.
    private static func transcriber() async -> SpeechTranscriber? {
        guard SpeechTranscriber.isAvailable, let locale = await SpeechTranscriber.supportedLocale(equivalentTo: Locale.current) else { return nil }
        let t = SpeechTranscriber(locale: locale, preset: .progressiveTranscription)
        do {
            if let request = try await AssetInventory.assetInstallationRequest(supporting: [t]) { try await request.downloadAndInstall() }
            return t
        } catch { return nil }
    }

    private func runDemo() {
        #if DEBUG
        guard let clip = Bundle.main.url(forResource: Self.demoClip, withExtension: "m4a") else { trouble = .failed; return }
        url = clip
        phase = .recording
        let bars = speechBars(seed: 7, count: Limit.voice * 4)
        demo = Task {
            var t = 0.0
            while phase == .recording {
                do { try await Task.sleep(for: .milliseconds(250)) } catch { return }
                t += 0.25
                if t > Self.demoSeconds { await stop(); return }
                ingest(level: Float(bars[min(Int(t * 4), bars.count - 1)]), at: t)
                let n = min(Int(t / 0.5), Self.demoWords.count)  // a word every half second, the newest still volatile
                heard = Heard()
                if n > 1 { heard.hear(Self.demoWords.prefix(n - 1).joined(separator: " ") + " ", isFinal: true) }
                if n > 0 { heard.hear(Self.demoWords[n - 1], isFinal: false) }
            }
        }
        #endif
    }
}

/// The record control: a 64pt Pomegranate disc, Pomegranate Hover while pressed. The one red thing in the sheet.
struct RecordStyle: ButtonStyle {
    var size: CGFloat = 64
    @Environment(\.isEnabled) private var enabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .frame(width: size, height: size)
            .background(!enabled ? Color.surface5 : configuration.isPressed ? Color.pomegranateHover : Color.pomegranate, in: .circle)
            .scaleEffect(configuration.isPressed ? 0.94 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

/// Bars in the feed's 2pt language. Growing: second by second from the left, Pomegranate, the seconds to come as quiet dots.
/// Taken: the whole take spread across the width, Text 3 at rest and Pomegranate up to `played` while it plays.
struct LiveWaveform: View {
    let levels: [Float]
    var growing = false
    var played = 0.0
    var playing = false
    var bar: CGFloat = 2
    var height: CGFloat = 28

    var body: some View {
        Canvas { c, size in
            let count = Int(size.width / 5), n = levels.count
            for i in 0..<count {
                let x = CGFloat(i) * 5
                let range = growing ? i * 4..<i * 4 + 4 : i * n / count..<max((i + 1) * n / count, i * n / count + 1)
                let level = Double(levels[min(range.lowerBound, n)..<min(range.upperBound, n)].max() ?? 0)
                let color: Color = growing ? (level > 0 ? .pomegranate : .text4) : playing && (x + bar / 2) / size.width < played ? .pomegranate : .text3
                let h = max(bar, size.height * level)
                c.fill(Path(roundedRect: CGRect(x: x, y: (size.height - h) / 2, width: bar, height: h), cornerRadius: bar / 2), with: .color(color))
            }
        }
        .frame(height: height)
    }
}

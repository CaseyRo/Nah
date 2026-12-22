import AVFAudio
import Speech
import Testing
import UIKit
@testable import Nah

struct ComposerTests {
    private func song() -> SongLinks {
        SongLinks(title: "Dreams", artist: "Fleetwood Mac", album: "Rumours", previewUrl: nil, trackViewUrl: nil, cover: "cover-dreams")
    }

    @Test func textStopsGrowingAtTenThousandCharacters() {
        var d = Draft(kind: .text)
        d.text = String(repeating: "a", count: 9_999); #expect(d.text.count == 9_999)
        d.text = String(repeating: "a", count: 10_000); #expect(d.text.count == 10_000)
        d.text += "b"; #expect(d.text.count == 10_000 && !d.text.hasSuffix("b"))
        d.text = String(repeating: "a", count: 12_000); #expect(d.text.count == 10_000)  // a paste
    }

    @Test func titleLineAndPlaceHaveTheirOwnLimits() {
        var d = Draft(kind: .text)
        d.title = String(repeating: "t", count: 150); #expect(d.title.count == 100)
        d.line = String(repeating: "l", count: 200); #expect(d.line.count == 140)
        d.place = String(repeating: "p", count: 200); #expect(d.place.count == 60)
    }

    @Test func postIsOnOnlyWhenThereIsSomethingToPost() {
        var text = Draft(kind: .text)
        #expect(!text.canPost)
        text.title = "A title"; text.place = "Home"; #expect(!text.canPost)  // a title alone is not a moment
        text.text = " \n "; #expect(!text.canPost)
        text.text = "Hello"; #expect(text.canPost)

        var photo = Draft(kind: .photo)
        photo.line = "A line"; #expect(!photo.canPost)
        photo.photo = UIImage(); #expect(photo.canPost)

        var music = Draft(kind: .music)
        #expect(!music.canPost)
        music.song = song(); #expect(music.canPost)

        var voice = Draft(kind: .voice)
        voice.line = "A line"; voice.place = "Home"; #expect(!voice.canPost)  // a line is not a moment without the take
        voice.take = take(); #expect(voice.canPost)
    }

    private func take(_ words: String? = "Hello there") -> Take {
        Take(url: URL(filePath: "/tmp/take.m4a"), seconds: 12, transcript: words)
    }

    @Test func aTakeIsSomethingEntered() {
        var d = Draft(kind: .voice)
        #expect(d.isEmpty)
        d.take = take(); #expect(!d.isEmpty)
    }

    @Test func aPostedVoiceMomentCarriesTheTakeAndItsSealedWords() throws {
        var d = Draft(kind: .voice)
        d.take = take(); d.line = " Listen "
        let m = try #require(d.moment(id: 4, by: Person(id: 0, name: "You"), at: .now))
        guard case .voice(let seconds, let line) = m.body else { Issue.record("not voice"); return }
        #expect(seconds == 12 && line == "Listen" && m.transcript == "Hello there" && m.audioURL == URL(filePath: "/tmp/take.m4a"))
        d.take = take(nil)
        #expect(try #require(d.moment(id: 5, by: Person(id: 0, name: "You"), at: .now)).transcript == nil)  // no on-device recognition: posts quietly
    }

    /// TCC answers on a background queue; a main-actor callback there kills the app (TestFlight 202612221009). Only when already
    /// answered on this simulator: the alert would wait for a tap.
    @Test(.enabled(if: SFSpeechRecognizer.authorizationStatus() != .notDetermined))
    func askingForSpeechSurvivesTheBackgroundAnswer() async { _ = await VoiceRecorder.speechAllowed() }

    /// The real start, not the demo. Only with the microphone refused: the simulator aborts in Apple's audio code when it has none to give.
    @Test(.enabled(if: AVAudioApplication.shared.recordPermission == .denied))
    func aRefusedMicrophoneSaysSo() async {
        let recorder = VoiceRecorder()
        await recorder.start()
        #expect(recorder.phase == .idle && recorder.trouble == .denied)
    }

    /// The audio thread's half of a real take, off the main actor as on the phone: every frame is written and metered.
    @Test func aTakeIsWrittenFromTheAudioThread() async throws {
        let clip = try AVAudioFile(forReading: #require(Bundle.main.url(forResource: VoiceRecorder.demoClip, withExtension: "m4a")))
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("take-\(UUID().uuidString).m4a")
        defer { try? FileManager.default.removeItem(at: url) }
        let (levels, meter) = AsyncStream.makeStream(of: Float.self)
        let writer = try TakeWriter(url: url, format: clip.processingFormat, converter: nil, input: nil) { level, _ in meter.yield(level) }
        try await Self.play(clip, into: writer.tap)
        writer.close()
        meter.finish()
        var loudest: Float = 0
        for await l in levels { loudest = max(loudest, l) }
        #expect(loudest > 0.1)
        let taken = try AVAudioFile(forReading: url)
        #expect(abs(Double(taken.length) / taken.processingFormat.sampleRate - Double(clip.length) / clip.processingFormat.sampleRate) < 0.2)
    }

    @concurrent private static func play(_ clip: sending AVAudioFile, into tap: sending AVAudioNodeTapBlock) async throws {
        while clip.framePosition < clip.length, let buffer = AVAudioPCMBuffer(pcmFormat: clip.processingFormat, frameCapacity: 2400) {
            try clip.read(into: buffer)
            tap(buffer, AVAudioTime(hostTime: 0))
        }
    }

    @Test func theTranscriptIsSealedAsTheFinalWordsAndNeverTheTail() {
        var h = Heard()
        #expect(h.sealed == nil)
        h.hear("Listen.", isFinal: false); #expect(h.sealed == nil && h.tail == "Listen.")
        h.hear("Listen. ", isFinal: true); #expect(h.sealed == "Listen." && h.tail.isEmpty)
        h.hear("That's hi", isFinal: false); h.hear("That's him.", isFinal: false)  // a volatile result replaces the last
        #expect(h.sealed == "Listen." && h.tail == "That's him.")
        h.hear("That's him.", isFinal: true); #expect(h.sealed == "Listen. That's him.")
    }

    @Test func recordingStopsAtSixtySeconds() {
        #expect(Limit.voice == 60)
        #expect(!voiceCapReached(59.9) && voiceCapReached(60))
        #expect(voiceSeconds(0.2) == 1 && voiceSeconds(12.01) == 13 && voiceSeconds(61) == 60)
    }

    @Test func aDraftIsEmptyOnlyWhenNothingWasEntered() {
        var d = Draft(kind: .text)
        #expect(d.isEmpty)
        d.place = "Home"; #expect(!d.isEmpty)
        d.place = ""; #expect(d.isEmpty)
        var m = Draft(kind: .music)
        m.song = song(); #expect(!m.isEmpty)
    }

    @Test func thePhonesPlaceFillsInButNeverReplacesTheirs() {
        var d = Draft(kind: .photo)
        d.locate("Prenzlauer Berg"); #expect(d.place == "Prenzlauer Berg" && d.isEmpty)  // closing asks nothing
        d.place = "Prenzlauer Berg"; #expect(d.isEmpty)  // the field writing back what it shows is not an edit
        d.place = ""; d.locate("Prenzlauer Berg"); #expect(d.place.isEmpty)  // cleared stays cleared
        d.place = "Home"; d.locate("Prenzlauer Berg"); #expect(d.place == "Home" && !d.isEmpty)
    }

    @Test func aPlaceIsTheNeighbourhoodAndNeverAStreet() {
        func name(_ short: String?, _ city: String?, street: String? = nil, district: String? = nil, precise: Bool = true) -> String? {
            Place.name(short: short, city: city, street: street, district: district, precise: precise)
        }
        #expect(name("Prenzlauer Allee 194, Prenzlauer Berg, Berlin", "Berlin", street: "Prenzlauer Allee", district: "Pankow") == "Prenzlauer Berg")
        #expect(name("Strandweg 80, The Hague", "The Hague", street: "Strandweg", district: "Scheveningen") == "Scheveningen")
        #expect(name("Zoo Palast, Hardenbergstraße, Berlin", "Berlin", street: "Hardenbergstraße", district: "Charlottenburg") == "Charlottenburg")
        #expect(name("Haus 4, Hof 2, Berlin", "Berlin") == "Berlin")
        #expect(name("Prenzlauer Allee 194, Prenzlauer Berg, Berlin", "Berlin", district: "Pankow", precise: false) == "Berlin")
        #expect(name(nil, nil) == nil)
    }

    @Test func aPostedMomentCarriesWhatWasEntered() throws {
        let me = Person(id: 0, name: "You")
        var t = Draft(kind: .text)
        t.title = "  "; t.text = " Hello "; t.place = "Home"
        let tm = try #require(t.moment(id: 1, by: me, at: .now))
        guard case .text(let title, let text) = tm.body else { Issue.record("not text"); return }
        #expect(title == nil && text == "Hello" && tm.place == "Home")

        var m = Draft(kind: .music)
        m.song = song(); m.line = "Road trip"
        let mm = try #require(m.moment(id: 2, by: me, at: .now))
        guard case .music(let name, let artist, let art) = mm.body else { Issue.record("not music"); return }
        #expect(name == "Dreams" && artist == "Fleetwood Mac" && art == "cover-dreams" && mm.line == "Road trip" && mm.place == nil)

        #expect(Draft(kind: .text).moment(id: 3, by: me, at: .now) == nil)
    }
}

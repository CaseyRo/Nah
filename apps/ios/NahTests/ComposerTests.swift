import AVFoundation
import MediaPlayer
import Speech
import Testing
import UIKit
@testable import Nah

@Suite(.serialized)  // the audio session is one for the whole app
struct ComposerTests {
    private func song() -> SongLinks {
        SongLinks(title: "Dreams", artist: "Fleetwood Mac", album: "Rumours", previewUrl: nil, trackViewUrl: nil, cover: "cover-dreams")
    }

    @Test func unpluggingTheHeadphonesPausesTheClip() async throws {
        let player = FocusPlayer()
        let url = try #require(Bundle.main.url(forResource: "voice-sam", withExtension: "m4a"))
        let run = Task { await player.run(url: url, fallback: 5, autoplay: true) }
        defer { run.cancel() }
        for _ in 0..<100 where !(player.ready && player.playing) { try await Task.sleep(for: .milliseconds(50)) }
        #expect(player.ready && player.playing)
        NotificationCenter.default.post(name: AVAudioSession.routeChangeNotification, object: nil,
                                        userInfo: [AVAudioSessionRouteChangeReasonKey: AVAudioSession.RouteChangeReason.oldDeviceUnavailable.rawValue])
        for _ in 0..<10 where player.playing { try await Task.sleep(for: .milliseconds(50)) }
        #expect(!player.playing)
    }

    @Test func aPausedOrFinishedClipLetsOtherAudioResume() async throws {
        let player = FocusPlayer()
        let url = try #require(Bundle.main.url(forResource: "voice-sam", withExtension: "m4a"))
        let run = Task { await player.run(url: url, fallback: 5, autoplay: true) }
        defer { run.cancel() }
        for _ in 0..<100 where !(player.ready && player.playing) { try await Task.sleep(for: .milliseconds(50)) }
        #expect(player.holdsAudio)
        player.toggle()
        #expect(!player.holdsAudio)
        player.toggle()
        #expect(player.holdsAudio)
        for _ in 0..<400 where player.holdsAudio { try await Task.sleep(for: .milliseconds(50)) }  // to the clip's end
        #expect(!player.holdsAudio && !player.playing)
    }

    @Test func aClipThatWillNotLoadGivesTheSessionBackAndIsNotPlaying() async throws {
        let player = FocusPlayer()
        let run = Task { await player.run(url: URL(filePath: "/nowhere.m4a"), fallback: 5, autoplay: true) }
        defer { run.cancel() }
        for _ in 0..<100 where !player.failed { try await Task.sleep(for: .milliseconds(50)) }
        #expect(player.failed && !player.playing && !player.holdsAudio)
        player.toggle()
        #expect(!player.playing && !player.holdsAudio)
    }

    @Test func aClipPlaysAfterOneThatWouldNotLoad() async throws {
        let player = FocusPlayer()
        let broken = Task { await player.run(url: URL(filePath: "/nowhere.m4a"), fallback: 5, autoplay: false) }
        for _ in 0..<100 where !player.failed { try await Task.sleep(for: .milliseconds(50)) }
        broken.cancel()
        await broken.value
        let url = try #require(Bundle.main.url(forResource: "voice-sam", withExtension: "m4a"))
        let run = Task { await player.run(url: url, fallback: 5, autoplay: false) }
        defer { run.cancel() }
        for _ in 0..<100 where !player.ready { try await Task.sleep(for: .milliseconds(50)) }
        player.toggle()
        #expect(!player.failed && player.playing)
    }

    @Test func aTakeStoppedBeforeAnySoundIsNoTake() async {
        let empty = recorder(opened: {})
        await empty.start()
        await empty.stop()
        #expect(empty.phase == .idle && empty.take == nil && empty.trouble == .failed && !empty.holdsAudio)
    }

    /// The steps the simulator cannot take, replaced: the microphone "opens" by taking the session only.
    private func recorder(opened: @escaping () -> Void, waiting: @escaping () async -> Void = {}) -> VoiceRecorder {
        let recorder = VoiceRecorder()
        recorder.askMicrophone = { true }
        recorder.makeWords = { await waiting(); return nil }
        recorder.openMicrophone = { [unowned recorder] _, _ in opened(); try recorder.takeAudio() }
        return recorder
    }

    @Test func aTakeNeverPlayedStillGivesTheSessionBack() async {
        let posted = recorder(opened: {})
        await posted.start()
        #expect(posted.phase == .recording && posted.holdsAudio)
        posted.ingest(level: 0.5, at: 1)
        await posted.stop()
        #expect(posted.phase == .taken && !posted.holdsAudio)

        let dropped = recorder(opened: {})
        await dropped.start()
        await dropped.reset()
        #expect(!dropped.holdsAudio)
    }

    @Test func aSecondTapWhileStartingRecordsOnlyOnce() async {
        var opened = 0
        let (gate, open) = AsyncStream.makeStream(of: Void.self)
        let recorder = recorder(opened: { opened += 1 }) { for await _ in gate { break } }
        let first = Task { await recorder.start() }
        while recorder.phase != .starting { await Task.yield() }
        await recorder.start()
        open.yield()
        await first.value
        #expect(opened == 1 && recorder.phase == .recording)
        await recorder.reset()
    }

    @Test func closingWhileStartingLeavesTheMicrophoneOff() async {
        for step in ["permission", "words"] {
            var opened = 0, waiting = false
            let (gate, open) = AsyncStream.makeStream(of: Void.self)
            let wait = { waiting = true; for await _ in gate { break } }
            let recorder = recorder(opened: { opened += 1 }) { if step == "words" { await wait() } }
            if step == "permission" { recorder.askMicrophone = { await wait(); return true } }
            let start = Task { await recorder.start() }
            while !waiting { await Task.yield() }
            await recorder.reset()
            open.yield()
            await start.value
            #expect(opened == 0 && recorder.phase == .idle && !recorder.holdsAudio, "\(step)")
        }
    }

    @Test func aPickedPhotoIsDecodedUprightAtNoMoreThan3000() async throws {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let big = UIGraphicsImageRenderer(size: CGSize(width: 4000, height: 2000), format: format).image { _ in }
        let turned = UIImage(cgImage: try #require(big.cgImage), scale: 1, orientation: .right)
        let data = try #require(turned.jpegData(compressionQuality: 0.8))
        let picked = try #require(await UIImage.picked(data))
        #expect(picked.pixels == CGSize(width: 1500, height: 3000) && picked.imageOrientation == .up)
        let pier = try #require(UIImage(named: "photo-pier")?.jpegData(compressionQuality: 0.8))
        let small = try #require(await UIImage.picked(pier))
        #expect(small.pixels == UIImage(named: "photo-pier")?.pixels, "never enlarged")
        #expect(await UIImage.picked(Data("not a photo".utf8)) == nil)
    }

    @Test func aDeepCropIsCutFromTheOriginalAtNoMoreThan3000() async throws {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let big = UIGraphicsImageRenderer(size: CGSize(width: 6000, height: 4000), format: format).image { _ in }
        // Stored sideways, as a portrait photo is.
        let turned = UIImage(cgImage: try #require(big.cgImage), scale: 1, orientation: .right)
        let data = try #require(turned.jpegData(compressionQuality: 0.8))
        let copy = try #require(await UIImage.picked(data))
        let deep = await copy.cut(Crop(shape: .square, zoom: 4), from: data)
        #expect(deep.pixels == CGSize(width: 1000, height: 1000), "the original's pixels, not the 500 of the 3000px copy")
        let whole = await copy.cut(Crop(), from: data)
        #expect(whole.pixels == CGSize(width: 2000, height: 3000))
    }

    @Test func theWaitForTheLookUpIsCapped() async {
        let slow = Task<Void, Never> { try? await Task.sleep(for: .seconds(60)) }
        let start = ContinuousClock.now
        await settle(slow, within: .milliseconds(100))
        #expect(slow.isCancelled && ContinuousClock.now - start < .seconds(5))
    }

    /// The same trap as speech: the answer comes on a background queue. Needs the permission already answered
    /// (`xcrun simctl privacy <sim> grant media-library berlin.casey.nah`), or the alert would wait for a tap.
    @Test(.enabled(if: MPMediaLibrary.authorizationStatus() != .notDetermined))
    func askingForAppleMusicSurvivesTheBackgroundAnswer() async { _ = await AppleMusic.request() }

    @Test func anAppleMusicSongIsPostedWithItsArtworkAndTakesLinksFromTheLookUp() throws {
        let art = UIImage()
        let now = try #require(NowSong(title: "Heroes", artist: "David Bowie", art: art, storeID: "0", playing: false))
        #expect(now.storeID == nil && now.label == "Last played in Apple Music")
        #expect(NowSong(title: nil, artist: "x", art: nil, storeID: "1", playing: true) == nil)

        let data = Data(#"{"resultCount":1,"results":[{"previewUrl":"https://a.test/p.m4a","trackViewUrl":"https://a.test/t"}]}"#.utf8)
        let found = try #require(AppleMusic.links(data, onto: now.song))
        #expect(found.title == "Heroes" && found.previewUrl == URL(string: "https://a.test/p.m4a") && found.trackViewUrl == URL(string: "https://a.test/t"))
        #expect(AppleMusic.links(Data(#"{"resultCount":0,"results":[]}"#.utf8), onto: now.song) == nil)

        var d = Draft(kind: .audio)
        d.song = now.song
        let m = try #require(d.moment(id: 1, by: Person(id: 0, name: "You"), at: .now))
        #expect(m.picture === art && m.song?.previewUrl == nil && m.song?.title == "Heroes")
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

        var music = Draft(kind: .audio)
        #expect(!music.canPost)
        music.song = song(); #expect(music.canPost)

        var voice = Draft(kind: .audio)
        voice.line = "A line"; voice.place = "Home"; #expect(!voice.canPost)  // a line is not a moment without the take
        voice.take = take(); #expect(voice.canPost)
    }

    private func take(_ words: String? = "Hello there") -> Take {
        Take(url: URL(filePath: "/tmp/take.m4a"), seconds: 12, transcript: words)
    }

    @Test func aTakeIsSomethingEntered() {
        var d = Draft(kind: .audio)
        #expect(d.isEmpty)
        d.take = take(); #expect(!d.isEmpty)
    }

    @Test func aPostedVoiceMomentCarriesTheTakeAndItsSealedWords() throws {
        var d = Draft(kind: .audio)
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

    @concurrent private static func play(_ clip: sending AVAudioFile, into tap: @Sendable (AVReadOnlyAudioPCMBuffer, AVAudioTime) -> Void) async throws {
        while clip.framePosition < clip.length, let buffer = AVAudioPCMBuffer(pcmFormat: clip.processingFormat, frameCapacity: 2400) {
            try clip.read(into: buffer)
            tap(AVReadOnlyAudioPCMBuffer(copying: buffer), AVAudioTime(hostTime: 0))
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
        var m = Draft(kind: .audio)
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
        // A point of interest as MapKit gives it: the neighbourhood is in the full address alone.
        func poi(_ short: String, _ full: String, street: String) -> String? {
            Place.name(short: short, full: full, city: "Berlin", street: street, district: "Pankow", precise: true)
        }
        #expect(poi("Prenzlauer Allee 193, Berlin", "Prenzlauer Allee 193, Prenzlauer Berg, 10405 Berlin, Germany", street: "Prenzlauer Allee") == "Prenzlauer Berg")
        #expect(poi("Berliner Allee 127, Berlin", "Berliner Allee 127, Weißensee, 13088 Berlin, Germany", street: "Berliner Allee") == "Weißensee")  // the city is in the street's name
        #expect(poi("Columbiadamm, Berlin", "Tempelhofer Feld, Columbiadamm, 10965 Berlin, Germany", street: "Columbiadamm") == "Pankow")
        #expect(poi("Prenzlauer Allee 193, Berlin", "Prenzlauer Allee 193, 10405 Berlin, Germany", street: "Prenzlauer Allee") == "Pankow")
    }

    @Test func aPostedMomentCarriesWhatWasEntered() throws {
        let me = Person(id: 0, name: "You")
        var t = Draft(kind: .text)
        t.title = "  "; t.text = " Hello "; t.place = "Home"
        let tm = try #require(t.moment(id: 1, by: me, at: .now))
        guard case .text(let title, let text) = tm.body else { Issue.record("not text"); return }
        #expect(title == nil && text == "Hello" && tm.place == "Home")

        var m = Draft(kind: .audio)
        m.song = song(); m.line = "Road trip"
        let mm = try #require(m.moment(id: 2, by: me, at: .now))
        guard case .music(let name, let artist, let art) = mm.body else { Issue.record("not music"); return }
        #expect(name == "Dreams" && artist == "Fleetwood Mac" && art == "cover-dreams" && mm.line == "Road trip" && mm.place == nil)

        #expect(Draft(kind: .text).moment(id: 3, by: me, at: .now) == nil)
    }

    @Test func aLateLookUpReplacesOnlyTheSongItWasAskedFor() throws {
        let asked = try #require(NowSong(title: "Heroes", artist: "David Bowie", art: nil, storeID: "1", playing: true)).song
        let next = try #require(NowSong(title: "Changes", artist: "David Bowie", art: nil, storeID: "2", playing: true)).song
        var found = asked
        found.previewUrl = URL(string: "https://a.test/p.m4a")

        var d = Draft(kind: .audio)
        d.song = next
        d.found(found, for: asked)
        #expect(d.song?.title == "Changes" && d.song?.previewUrl == nil)
        d.song = asked
        d.found(found, for: asked)
        #expect(d.song?.previewUrl != nil)
    }

    private let wide = CGSize(width: 4000, height: 3000)

    @Test func theWholePhotoInEachShape() {
        #expect(Crop().rect(in: wide) == CGRect(x: 0, y: 0, width: 4000, height: 3000))
        #expect(Crop(shape: .square).rect(in: wide) == CGRect(x: 500, y: 0, width: 3000, height: 3000))
        #expect(Crop(shape: .threeTwo).rect(in: wide) == CGRect(x: 0, y: 167, width: 4000, height: 2667))
        #expect(Crop(shape: .threeTwo).rect(in: CGSize(width: 3000, height: 4000)) == CGRect(x: 0, y: 1000, width: 3000, height: 2000))
    }

    @Test func theCropNeverLeavesThePhotoAtTheExtremes() {
        let corner = Crop(shape: .square, zoom: 99, center: CGPoint(x: 9, y: -9))
        #expect(corner.rect(in: wide) == CGRect(x: 3400, y: 0, width: 600, height: 600))
        #expect(Crop(zoom: 0.1, center: .zero).rect(in: wide) == CGRect(x: 0, y: 0, width: 4000, height: 3000))
        #expect(Crop(shape: .square, zoom: 5).rect(in: CGSize(width: 1, height: 1)).width <= 1)
    }

    @Test func aDragAndAPinchInViewPointsMoveThePixelRect() {
        var c = Crop(zoom: 2)
        c.drag(CGSize(width: 40, height: -20), frame: 400, image: wide)  // 2000 pixels in 400 points
        #expect(c.rect(in: wide) == CGRect(x: 800, y: 850, width: 2000, height: 1500))

        var p = Crop()
        p.pinch(2, at: CGPoint(x: -200, y: -150), frame: 400, image: wide)  // about the top left corner, which stays
        #expect(p.rect(in: wide) == CGRect(x: 0, y: 0, width: 2000, height: 1500))

        var edge = Crop()
        edge.drag(CGSize(width: 90, height: 0), frame: 400, image: wide)
        edge.drag(CGSize(width: 90, height: 0), frame: 400, image: wide)
        #expect(edge.center.x < 0.5 - 900.0 / 4000 && edge.center.x > 0.5 - 1800.0 / 4000, "past the edge it resists")
        #expect(edge.clamped(in: wide) == Crop())
    }

    /// Portrait photos carry their rotation in EXIF: the pixels are stored sideways.
    @Test func aPortraitPhotoIsCroppedUprightAtFullResolution() async throws {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        // Stored 400 x 200, left half red; turned right for display it is 200 x 400 with red on top.
        let stored = UIGraphicsImageRenderer(size: CGSize(width: 400, height: 200), format: format).image {
            UIColor.blue.setFill(); $0.fill(CGRect(x: 0, y: 0, width: 400, height: 200))
            UIColor.red.setFill(); $0.fill(CGRect(x: 0, y: 0, width: 200, height: 200))
        }
        let photo = UIImage(cgImage: try #require(stored.cgImage), scale: 1, orientation: .right)
        var d = Draft(kind: .photo)
        d.photo = photo
        let crop = Crop(shape: .square, center: .zero)  // the top square
        d.apply(crop, cut: await photo.cropped(to: crop.rect(in: photo.pixels)))
        let posted = try #require(d.moment(id: 1, by: Person(id: 0, name: "You"), at: .now)?.picture)
        #expect(posted.size == CGSize(width: 200, height: 200) && posted.imageOrientation == .up)
        let cg = try #require(posted.cgImage)
        var rgba = [UInt8](repeating: 0, count: 4)
        let context = try #require(CGContext(data: &rgba, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
                                             space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        context.draw(cg, in: CGRect(x: 0, y: 0, width: 1, height: 1))  // the whole crop averaged: all red
        #expect(rgba[0] > 200 && rgba[2] < 60)
        #expect(d.photo === photo, "the original is kept")
        d.photo = photo
        #expect(d.crop == nil && d.cropped == nil, "a new photo starts uncropped")
    }

    @Test func aSpotNeedsAChoiceAndCarriesWhoIsThere() throws {
        let me = Person(id: 0, name: "You"), maya = Person(id: 1, name: "Maya"), jonas = Person(id: 4, name: "Jonas")
        var d = Draft(kind: .spot)
        #expect(!d.canPost && d.isEmpty)
        d.toggle(maya); d.toggle(jonas); d.toggle(maya); d.toggle(maya)  // again takes one off
        #expect(d.with == [jonas, maya] && !d.canPost && !d.isEmpty)
        d.query = "  The roof "; #expect(!d.canPost)  // typed is not chosen
        d.spot = Place.rows(typed: d.query, around: [], found: []).first
        d.line = " Come up "
        let m = try #require(d.moment(id: 6, by: me, at: .now))
        guard case .spot(let name, let area, let with) = m.body else { Issue.record("not a spot"); return }
        #expect(name == "The roof" && area == nil && with == [jonas, maya] && m.line == "Come up" && m.place == nil)
        d.query = "The roo"; #expect(d.spot == nil)
        d.query = String(repeating: "a", count: 90); #expect(d.query.count == Limit.spot)
    }

    @Test func theTypedWordsComeFirstThenWhatFits() {
        let around = [Spot(name: "Wedding", area: "Berlin"), Spot(name: "Café Pförtner", area: "Wedding, Berlin")]
        let further = [Spot(name: "Pförtnerhaus", area: "Weimar"), around[1]]
        #expect(Place.rows(typed: "  ", around: around, found: further) == around)
        #expect(Place.rows(typed: " pfor ", around: around, found: further) == [Spot(name: "pfor", area: nil), around[1], further[0]])
    }

    @Test func lookUpResultsAreNearestFirstOnceEachAndEightAtMost() {
        let found = (1...10).reversed().map { (spot: Spot(name: "Spot \($0)", area: "Berlin"), distance: Double($0)) }
        let twice = found + [(spot: Spot(name: "spot 1", area: "berlin"), distance: 0.5)]
        #expect(Place.nearest(twice).map(\.name) == ["spot 1"] + (2...8).map { "Spot \($0)" })
    }

    @Test func theNamesAtASpotAreASentenceAndNeverANumber() {
        #expect(withWords([]) == nil)
        #expect(withWords(["you"]) == "with you")
        #expect(withWords(["Maya", "Jonas"]) == "with Maya and Jonas")
        #expect(withWords(["Maya", "Jonas", "you"]) == "with Maya, Jonas and you")
        #expect(withWords(["Maya", "Jonas", "Lotte", "Ana"]) == "with Maya, Jonas, Lotte and others")
    }

    @Test func aPlaceHasNoLineBreaks() {
        #expect(placeEdit("Kreuz\nberg", from: "Kreuzberg") == ("Kreuzberg", true))  // Return, wherever the caret stood
        #expect(placeEdit("Kreuzberg\n", from: "Kreuzbreg") == ("Kreuzberg", true))  // Return, autocorrect in the same edit
        #expect(placeEdit("Kreuzberg\nBerlin", from: "") == ("Kreuzberg Berlin", false))  // pasted
        #expect(placeEdit("Berlin", from: "Berli") == ("Berlin", false))
    }
}

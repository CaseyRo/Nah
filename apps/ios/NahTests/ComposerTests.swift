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

        #expect(!Draft(kind: .voice).canPost)
    }

    @Test func aDraftIsEmptyOnlyWhenNothingWasEntered() {
        var d = Draft(kind: .text)
        #expect(d.isEmpty)
        d.place = "Home"; #expect(!d.isEmpty)
        d.place = ""; #expect(d.isEmpty)
        var m = Draft(kind: .music)
        m.song = song(); #expect(!m.isEmpty)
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

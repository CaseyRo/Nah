import Testing
import UIKit
@testable import Nah

struct EditPageTests {
    private var mock: Circle { Circle.mocked(now: .now) }

    @Test func anEditedProfileAppliedTwiceChangesOnlyYou() {
        for at in [Date.now, nil] {  // after a first run, and without one
            var p = Profile(mock.me)
            (p.name, p.at, p.words) = ("Kim", at, at == nil ? "" : "Hello.")
            let once = mock.with(p)
            p.name = "Ada"
            let twice = once.with(p)
            #expect(twice.me.ownName == "Ada" && twice.people.first == twice.me)
            #expect(twice.moments.map(\.id) == once.moments.map(\.id) && twice.earlier.map(\.id) == once.earlier.map(\.id))
            #expect((twice.moments + twice.earlier).filter { $0.by.id == 0 }.allSatisfy { $0.by == twice.me })
            #expect(twice.moments.flatMap(\.reactions).filter { $0.0.id == 0 }.allSatisfy { $0.0 == twice.me })
            // Without a first run, none of your moments makes way for a first one.
            if at == nil { #expect(once.moments(of: once.me).count == mock.moments(of: mock.me).count && once.me.said == nil) }
        }
    }

    @Test func removedPicturesAreGone() {
        var p = Profile(mock.me)
        #expect(p.face != nil && p.header != nil)
        (p.face, p.header) = (nil, nil)
        let me = mock.with(p).me
        #expect(me.picture == nil && me.cover == nil && me.face == nil && me.header == nil)
    }

    @Test func neverAskedIsNotDeclined() {
        var p = Profile(mock.me)
        #expect(p.gender == .chosen("Man") && p.pronouns == .chosen("he/him") && p.orientation == nil)
        #expect(p.settled(from: p).orientation == nil)
        let before = p
        (p.orientation, p.gender, p.name) = (.own("  "), .declined, "  ")
        let after = p.settled(from: before)
        #expect(after.orientation == nil && after.gender == .declined && after.name == "You")
        p.orientation = .own(" both ")
        #expect(p.settled(from: before).orientation == .own("both"))
    }

    @Test func aRunAgainLeavesTheProfileUntilYouArrive() {
        let store = ProfileStore(folder: URL.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory))
        defer { try? FileManager.default.removeItem(at: store.folder) }
        var p = Profile(mock.me)
        (p.words, p.at) = ("Hello.", .now)
        store.replace(with: p)
        store.again.save(p.again)
        store.again.savePictures(p.again)
        #expect(store.load()?.words == "Hello.")
        #expect(store.again.load()?.step == .invited && store.again.load()?.words == "" && store.again.load()?.name == "You" && store.again.load()?.face != nil)
        store.replace(with: p)
        #expect(store.again.load() == nil && store.load() != nil)
    }

    @Test(arguments: [Answer.declined, .chosen("Woman")]) func goingThroughItAgainKeepsYourPronouns(gender: Answer) {
        var p = Profile(name: "Kim", gender: gender, pronouns: .chosen("they/them")).again
        p.suggestPronouns()
        #expect(p.pronouns == .chosen("they/them"))
        p = Profile(name: "Kim", gender: .chosen("Woman"), pronouns: .chosen("she/her")).again
        p.gender = .chosen("Man")
        p.suggestPronouns()
        #expect(p.pronouns == .chosen("he/him"))  // only ever suggested: it follows
    }
}

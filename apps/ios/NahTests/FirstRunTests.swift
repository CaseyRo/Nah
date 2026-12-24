import Foundation
import Testing
import UIKit
@testable import Nah

struct FirstRunTests {
    private func picture(_ width: CGFloat, _ height: CGFloat) -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: CGSize(width: width, height: height), format: format).image { $0.fill(CGRect(x: 0, y: 0, width: width, height: height)) }
    }

    @Test func anUpdateIsNotAnInstallation() {
        let installed = Date(timeIntervalSince1970: 1_800_000_000)
        #expect(isNewInstallation(data: installed, bundle: installed))
        #expect(isNewInstallation(data: installed.addingTimeInterval(120), bundle: installed))
        #expect(isNewInstallation(data: installed, bundle: installed.addingTimeInterval(120)))
        #expect(!isNewInstallation(data: installed, bundle: installed.addingTimeInterval(86_400)))
        #expect(!isNewInstallation(data: nil, bundle: installed))
        #expect(!isNewInstallation(data: installed, bundle: nil))
    }

    @Test func pronounsFollowTheGenderUntilYouChooseYourOwn() {
        var p = Profile()
        for (gender, pronouns) in [("Woman", "she/her"), ("Man", "he/him"), ("Non-binary", "they/them")] {
            p.gender = .chosen(gender)
            p.suggestPronouns()
            #expect(p.pronouns == .chosen(pronouns))
        }
        for gender in [Answer.own("Woman"), .declined] {
            p.gender = gender
            p.suggestPronouns()
            #expect(p.pronouns == nil)
        }
        (p.pronouns, p.ownPronouns, p.gender) = (.chosen("he/him"), true, .chosen("Woman"))
        p.suggestPronouns()
        #expect(p.pronouns == .chosen("he/him"))
    }

    @Test func answersNeedSomethingAndTheSlowBeatIsNotPlayedTwice() {
        #expect(!Answer.own("   ").isGiven)
        #expect(Answer.own(" x ").isGiven && Answer.declined.isGiven)
        #expect(Answer.declined.shown == nil)
        #expect((ProfileLimit.name, ProfileLimit.ownWords, ProfileLimit.words) == (50, 40, 2000))
        #expect("  Kim ".taken(50) == "Kim" && String(repeating: "a", count: 51).taken(50).count == 50)
        #expect("  abc def".taken(4) == "abc")
        #expect(Step.beat.resumed == .question && Step.gender.resumed == .gender)
        #expect(Step.invited.back == nil && Step.name.back == .invited && Step.beat.back == nil && Step.question.back == nil && Step.photo.back == nil)
    }

    private var kim: Profile {
        var p = Profile(step: .done, name: " Kim ", gender: .own("a bit of both"), pronouns: .declined, orientation: .chosen("Queer"), words: "Hello.", at: .now)
        p.face = picture(600, 600)
        return p
    }

    @Test func aProfileChangesYouEverywhereAndNobodyElse() {
        let mock = Circle.mocked(now: .now).sized(6)
        let circle = mock.with(kim)
        let all = circle.moments + circle.earlier + [circle.arriving!]
        #expect(circle.me.name == "You" && circle.me.ownName == "Kim" && circle.me.about == "a bit of both · Queer")
        #expect(circle.me.face == nil && circle.me.header == nil && circle.me.picture != nil)
        #expect(circle.people.first == circle.me)
        #expect(all.filter { $0.by.id == 0 }.allSatisfy { $0.by == circle.me })
        #expect(all.flatMap(\.reactions).filter { $0.0.id == 0 }.allSatisfy { $0.0 == circle.me })
        #expect(circle.people.dropFirst().elementsEqual(mock.people.dropFirst()))
        let others = { (c: Circle) in (c.moments + c.earlier).filter { $0.by.id != 0 }.map(\.by) }
        #expect(others(circle) == others(mock))
        // Your first moment takes the place of the mock's own first one, at its own date.
        let yours = circle.moments(of: circle.me), mocks = mock.moments(of: mock.me)
        #expect(yours.count == mocks.count)
        #expect(yours.first?.id == Moment.firstID && circle.moments.first?.id == Moment.firstID)
        #expect(!yours.contains { $0.id == mocks.last!.id })
        #expect(quote(of: circle.me, moments: yours) == "Hello.")
    }

    @Test func yourReactionsMoveAlong() {
        var mock = Circle.mocked(now: .now)
        mock.moments[0].reactions = [(mock.me, .love)]
        let circle = mock.with(kim)
        #expect(circle.moments.first { $0.id == mock.moments[0].id }!.reactions[0].0 == circle.me)
    }

    @Test func rightAfterArrivingYourOlderMomentsAreNotThere() {
        let mock = Circle.mocked(now: .now)
        let circle = mock.with(kim, arriving: true)
        #expect(circle.moments(of: circle.me).map(\.id) == [Moment.firstID])
        #expect(quote(of: circle.me, moments: circle.moments(of: circle.me)) == nil)
        #expect(circle.moments.count == mock.moments.filter { $0.by != mock.me }.count + 1)
        let quiet = circle.quiet(inviter: "Maya")
        #expect(quiet.moments.map(\.id) == [Moment.firstID] && quiet.arriving == nil && quiet.quietInviter == "Maya")
    }

    @Test func withoutAProfileNothingIsDifferent() {
        let circle = Circle.mocked(now: .now)
        #expect(circle.me == Person(id: 0, name: "You", face: "face-you", header: "header-you", gender: "Man", pronouns: "he/him"))
        #expect(circle.me.ownName == "You" && circle.quietInviter == nil)
    }

    @Test func theQuoteComesWithTheSecondMoment() {
        let circle = Circle.mocked(now: .now)
        let maya = circle.people[1], theirs = circle.moments(of: maya)
        #expect(quote(of: maya, moments: theirs) == "That we finally found a flat with a balcony")
        #expect(quote(of: maya, moments: Array(theirs.suffix(1))) == nil)
    }

    @Test func aProfileIsSavedAndReadAgain() throws {
        let store = ProfileStore(folder: URL.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory))
        defer { try? FileManager.default.removeItem(at: store.folder) }
        #expect(!store.exists && !store.unreadable && store.load() == nil)
        var p = kim
        p.face = picture(900, 1200)
        p.header = picture(4000, 3000)
        store.save(p)
        store.savePictures(p)
        let json = store.folder.appending(path: "profile.json").path
        try FileManager.default.setAttributes([.posixPermissions: 0], ofItemAtPath: json)
        #expect(store.unreadable)  // as on a locked phone
        try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: json)
        #expect(!store.unreadable)
        let read = try #require(store.load())
        #expect((read.step, read.name, read.gender, read.pronouns, read.orientation, read.words) == (p.step, p.name, p.gender, p.pronouns, p.orientation, p.words))
        #expect(read.face?.pixels == CGSize(width: 600, height: 600))
        #expect(read.header?.pixels == CGSize(width: 2000, height: 1500))
        #expect(try store.folder.resourceValues(forKeys: [.isExcludedFromBackupKey]).isExcludedFromBackup == true)
        (p.face, p.header) = (nil, nil)
        store.savePictures(p)
        #expect(store.load()?.face == nil && store.load()?.header == nil)
    }
}

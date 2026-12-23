import Foundation
import Testing
@testable import Nah

struct PersonPageTests {
    @Test func aPageHoldsOnePersonNewestFirstAndEndsAtTheFirstMoment() {
        let circle = Circle.mocked(now: .now)
        let ids = (circle.moments + circle.earlier).map(\.id) + [circle.arriving!.id]
        #expect(Set(ids).count == ids.count)
        for p in circle.people {
            let theirs = circle.moments(of: p)
            #expect(theirs.allSatisfy { $0.by == p })
            #expect(zip(theirs, theirs.dropFirst()).allSatisfy { $0.at > $1.at })
            #expect((4...9).contains(theirs.count), "\(p.name): \(theirs.count)")
            guard case .text = theirs.last?.body else { Issue.record("\(p.name)'s first moment is not a text"); continue }
        }
        // Older moments stay off the feed, and all of them are older than it.
        #expect(circle.earlier.map(\.at).max()! < circle.moments.map(\.at).min()!)
        let maya = circle.people[1]
        #expect(circle.moments(of: maya).count > pageLength)
        var posted = circle.arriving!
        posted.at = .now
        #expect(circle.moments(of: posted.by, added: [posted]).first?.id == posted.id)
        #expect(circle.moments(of: maya, added: [posted]).map(\.id) == circle.moments(of: maya).map(\.id))
    }

    @Test func endingAConnectionLeavesNothingOfThem() {
        let circle = Circle.mocked(now: .now)
        let sam = circle.people[2]
        let after = circle.without(sam)
        let left = after.moments + after.earlier
        #expect(after.people == circle.people.filter { $0 != sam })
        #expect(left.allSatisfy { $0.by != sam && !$0.reactions.contains { $0.0 == sam } })
        #expect(left.map(\.id) == (circle.moments + circle.earlier).filter { $0.by != sam }.map(\.id))
        #expect(left.first { $0.id == 2 }?.reactions.map(\.0.name) == ["Maya"])
        #expect(after.arriving == nil)  // the pull's moment was Sam's
        #expect(circle.without(circle.people[1]).arriving?.id == circle.arriving?.id)
    }

    @Test func theCaptionLineDropsWhatIsDeclined() {
        #expect(Person(id: 1, name: "A", gender: "Woman", pronouns: "she/her", orientation: "Bisexual").about == "Woman · she/her · Bisexual")
        #expect(Person(id: 1, name: "A", gender: "Man", orientation: "Gay").about == "Man · Gay")
        #expect(Person(id: 1, name: "A", pronouns: "they/them").about == "they/them")
        #expect(Person(id: 1, name: "A").about == nil)
    }
}

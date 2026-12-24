import Foundation
import SwiftUI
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
            #expect((4...10).contains(theirs.count), "\(p.name): \(theirs.count)")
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

    @Test func endingAConnectionTakesTheirNameOutOfSpots() {
        let circle = Circle.mocked(now: .now)
        let maya = circle.people[1], lotte = circle.people[5]
        func names(_ c: Nah.Circle, _ id: Int) -> [String] {
            if case .spot(_, _, let with) = (c.moments + c.earlier).first(where: { $0.id == id })?.body { with.map(\.name) } else { [] }
        }
        #expect(names(circle, 17) == ["You"] && names(circle, 144) == [maya.name, lotte.name])
        #expect(names(circle.without(maya), 144) == [lotte.name])
    }

    @Test func theCaptionLineDropsWhatIsDeclined() {
        #expect(Person(id: 1, name: "A", gender: "Woman", pronouns: "she/her", orientation: "Bisexual").about == "Woman · she/her · Bisexual")
        #expect(Person(id: 1, name: "A", gender: "Man", orientation: "Gay").about == "Man · Gay")
        #expect(Person(id: 1, name: "A", pronouns: "they/them").about == "they/them")
        #expect(Person(id: 1, name: "A").about == nil)
    }
}

/// DESIGN.md, Header photo: the fades hold 4.5:1 on a pure white picture.
struct HeaderFadeTests {
    private func luminance(_ rgb: [CGFloat]) -> CGFloat {
        zip(rgb, [0.2126, 0.7152, 0.0722]).reduce(0) { $0 + $1.1 * ($1.0 <= 0.04045 ? $1.0 / 12.92 : pow(($1.0 + 0.055) / 1.055, 2.4)) }
    }

    private func rgb(_ color: Color) -> [CGFloat] {
        var (r, g, b, a): (CGFloat, CGFloat, CGFloat, CGFloat) = (0, 0, 0, 0)
        UIColor(color).resolvedColor(with: UITraitCollection(userInterfaceStyle: .dark)).getRed(&r, green: &g, blue: &b, alpha: &a)
        return [r, g, b]
    }

    private func contrast(_ text: [CGFloat], fade: Double) -> CGFloat {
        let ground = rgb(.ink).map { CGFloat(fade) * $0 + (1 - CGFloat(fade)) }  // over white
        return (luminance(text) + 0.05) / (luminance(ground) + 0.05)
    }

    @MainActor @Test func lightTextHoldsOnAWhitePicture() {
        #expect(contrast(rgb(.text1), fade: HeaderFade.words) >= 4.5)  // from the name's first line down
        #expect(contrast([1, 1, 1], fade: HeaderFade.status) >= 4.5)  // the status bar
    }
}

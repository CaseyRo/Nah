import CoreGraphics
import Testing
@testable import Nah

struct CircleRingTests {
    /// The space under the title: small, standard and large phone.
    nonisolated static let areas = [CGSize(width: 390, height: 660), CGSize(width: 402, height: 690), CGSize(width: 440, height: 770)]
    let name = CGSize(width: 52, height: 17), you = CGSize(width: 36, height: 17)

    @Test(arguments: [6, 7, 12], areas)
    func ringPlacesEveryoneWithoutOverlap(n: Int, area: CGSize) throws {
        let ring = try #require(circleRing(names: Array(repeating: name, count: n), you: you, area: area, largeText: false))
        #expect(ring.seats.count == n && ring.face == (n <= 6 ? 80 : 68))
        #expect(abs(ring.seats[0].x - area.width / 2) < 0.5 && ring.seats[0].y == ring.seats.map(\.y).min())
        #expect(ring.seats[1].x > ring.seats[0].x)  // clockwise
        #expect(n > 6 ? ring.line.height > ring.line.width : ring.line.height == ring.line.width)
        for (i, p) in ring.seats.enumerated() {
            #expect(p.x - ring.face / 2 >= 0 && p.x + ring.face / 2 <= area.width && p.y - ring.face / 2 >= 0 && p.y + ring.face / 2 + 23 <= area.height)
            #expect(hypot(p.x - ring.me.x, p.y - ring.me.y) >= ring.face / 2 + 48)
            for q in ring.seats[(i + 1)...] { #expect(hypot(p.x - q.x, p.y - q.y) >= ring.face) }
        }
        // Evenly along the oval: neighbours are as far apart as each other, within what the curve bends.
        let steps = ring.seats.indices.map { hypot(ring.seats[$0].x - ring.seats[($0 + 1) % n].x, ring.seats[$0].y - ring.seats[($0 + 1) % n].y) }
        #expect(steps.max()! / steps.min()! < 1.3)
    }

    @Test func ringOrWall() {
        func ring(_ n: Int, _ area: CGSize = CircleRingTests.areas[1], largeText: Bool = false) -> Bool {
            circleRing(names: Array(repeating: name, count: n), you: you, area: area, largeText: largeText) != nil
        }
        #expect(ring(12) && !ring(13))
        #expect(!ring(6, largeText: true))
        #expect(!ring(12, CGSize(width: 375, height: 480)))  // no room: the wall
        #expect(playsTheMove(lastRing: [1], count: 13, moved: false))
        #expect(!playsTheMove(lastRing: [1], count: 13, moved: true))
        #expect(!playsTheMove(lastRing: [1], count: 12, moved: false))  // never because of text size or phone size alone
        #expect(!playsTheMove(lastRing: nil, count: 13, moved: false))
    }

    @Test func wallIsFlushStaggeredAndScrolls() {
        let wall = Wall(nameHeights: Array(repeating: 20, count: 7), width: 402, columns: 3)
        #expect(wall.face == 98 && wall.centres[0].x == 73 && wall.centres[2].x == 402 - 73)
        #expect(wall.centres[1].y == wall.centres[0].y + 34 && wall.centres[3].y == wall.centres[0].y + 98 + 8 + 20 + 22)
        #expect(wall.height > wall.centres[6].y + 49)
    }

    @Test func membersByNameWithoutYou() {
        let circle = Circle.mocked(now: .now)
        #expect(circle.members(6).map(\.name) == ["Ana", "Bram", "Jonas", "Lotte", "Maya", "Sam"])
        #expect(circle.members(13).count == 13 && circle.members(40).count == 40 && !circle.members(40).contains(circle.me))
        #expect(Set(circle.members(40).map(\.name)).count == 40)
        // Whoever leaves is not replaced, be they in the mock or one of the extra people.
        let ada = Circle.extras[0], left = circle.without(circle.people[2]).without(ada)
        #expect(left.members(6).map(\.name) == ["Ana", "Bram", "Jonas", "Lotte", "Maya"])
        #expect(left.members(13).count == 11 && !left.members(13).contains(ada) && !left.has(ada) && left.has(left.me))
        #expect(Circle.extras.count == 94 && Circle.extras.compactMap(\.face).count == 45)
        #expect(Circle.extras.allSatisfy { circle.moments(of: $0).count == 1 && !circle.moments.map(\.by).contains($0) })
    }
}

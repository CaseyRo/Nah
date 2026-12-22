import Foundation
import Testing
import UIKit
@testable import Nah

struct ClockTests {
    @Test func thePullDateKeepsClearOfTheScreenEdge() {
        #expect(Lane.clockX - Lane.pullDateWidth / 2 >= 4)
    }

    @Test func everyPullDateFitsAtItsLargestSize() {
        let size = UIFont.preferredFont(forTextStyle: .caption1,
            compatibleWith: UITraitCollection(preferredContentSizeCategory: .extraLarge)).pointSize
        let font = UIFont.systemFont(ofSize: size, weight: .medium)
        let widest = (0..<366).map { (clockDate(at(1, 12).addingTimeInterval(86_400 * Double($0))) as NSString).size(withAttributes: [.font: font]).width }.max()!
        #expect(widest * Lane.pullDateScale <= Lane.pullDateWidth)
    }

    let cal = Calendar.current
    func at(_ day: Int, _ h: Int, _ m: Int = 0) -> Date {
        cal.date(from: DateComponents(year: 2026, month: 12, day: day, hour: h, minute: m))!
    }
    func tod(_ d: Date) -> Int { let c = cal.dateComponents([.hour, .minute], from: d); return (c.hour! % 12) * 60 + c.minute! }
    func two(_ a: Date, _ b: Date) -> [ClockLabel] { [ClockLabel(id: 1, y: 100, time: a), ClockLabel(id: 2, y: 300, time: b)] }

    @Test func onALabel() {
        let l = two(at(13, 17, 40), at(13, 15, 40))
        #expect(clockReading(labels: l, middleY: 300) == ClockReading(time: l[1].time, day: l[1].time))
        #expect(clockReading(labels: l, middleY: 0)?.time == l[0].time)  // above the first
        #expect(clockReading(labels: l, middleY: 999)?.time == l[1].time)  // below the last
    }

    @Test func halfwayBetweenTwoHoursApart() {
        let r = clockReading(labels: two(at(13, 17, 40), at(13, 15, 40)), middleY: 200)!
        #expect(tod(r.time) == tod(at(13, 16, 40)))
    }

    @Test func acrossMidnightWithinNineAndAHalfHours() {
        let l = two(at(14, 2), at(13, 16, 30))  // midnight is 2 / 9.5 of the way down
        #expect(cal.component(.day, from: clockReading(labels: l, middleY: 100 + 200 * 0.1)!.day) == 14)
        #expect(cal.component(.day, from: clockReading(labels: l, middleY: 100 + 200 * 0.3)!.day) == 13)
    }

    @Test func acrossAGapOverTwelveHours() {
        let (a, b) = (at(15, 9, 15), at(13, 21, 5))  // 36 h 10 min
        let l = two(a, b)
        #expect(cal.component(.day, from: clockReading(labels: l, middleY: 100 + 200 * 0.49)!.day) == 15)
        #expect(cal.component(.day, from: clockReading(labels: l, middleY: 100 + 200 * 0.5)!.day) == 13)
        let end = clockStep(from: a, to: b, f: 1)
        #expect(tod(end.time) == tod(b))  // lands on the next moment's time of day
        #expect(tod(clockStep(from: a, to: b, f: 0).time) == tod(a))
    }

    @Test func secondHandFollowsTheTime() {
        let l = [ClockLabel(id: 1, y: 100, time: at(13, 18)), ClockLabel(id: 2, y: 300, time: at(13, 16)),
                 ClockLabel(id: 3, y: 400, time: at(13, 15))]
        #expect(secondHandAdvance(labels: l, from: 100, to: 200) == -0.5)  // half a step into the past: back
        #expect(secondHandAdvance(labels: l, from: 200, to: 100) == 0.5)  // back up toward now: forward
        #expect(secondHandAdvance(labels: l, from: 100, to: 400) == -2)  // one turn per moment, however tall its row
        #expect(secondHandAdvance(labels: l, from: 0, to: 100) == 0)  // above the first moment
    }

    @Test func oneLabelAndNone() {
        let one = [ClockLabel(id: 1, y: 100, time: at(13, 12))]
        #expect(clockReading(labels: one, middleY: 500)?.time == one[0].time)
        #expect(clockReading(labels: [], middleY: 500) == nil)
    }

    @Test func theThirdPullWithinAMinuteIsOneTooMany() {
        let now = at(13, 12)
        func pulls(_ ago: [Double]) -> [Date] { ago.map { now.addingTimeInterval(-$0) } }
        #expect(!refreshIsNagging(pulls: pulls([10, 0]), now: now))
        #expect(refreshIsNagging(pulls: pulls([59, 10, 0]), now: now))
        #expect(!refreshIsNagging(pulls: pulls([61, 10, 0]), now: now))
        #expect(refreshIsNagging(pulls: pulls([30, 20, 10, 0]), now: now))
    }
}

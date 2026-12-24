import Foundation
import Testing
@testable import Nah

@MainActor
struct DaysTests {
    let cal: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Europe/Berlin")!
        return c
    }()
    func at(_ y: Int, _ mo: Int, _ d: Int, _ h: Int = 12, _ m: Int = 0, _ s: Int = 0) -> Date {
        cal.date(from: DateComponents(year: y, month: mo, day: d, hour: h, minute: m, second: s))!
    }
    func name(_ d: Date, _ now: Date) -> DayName { dayName(d, now: now, calendar: cal) }

    @Test func theNamesByHowLongAgo() {
        let now = at(2026, 12, 24)
        #expect(name(at(2026, 12, 24, 0, 1), now) == DayName(title: "Today", date: "24 Dec", spoken: "Today, Thursday 24 December"))
        #expect(name(at(2026, 12, 23), now) == DayName(title: "Yesterday", date: "23 Dec", spoken: "Yesterday, Wednesday 23 December"))
        #expect(name(at(2026, 12, 22), now) == DayName(title: "Tuesday", date: "22 Dec", spoken: "Tuesday 22 December"))
        #expect(name(at(2026, 12, 18), now).title == "Friday")  // six days
        #expect(name(at(2026, 12, 17), now) == DayName(title: "Thursday 17 December", spoken: "Thursday 17 December"))  // seven
    }

    @Test func anotherYearIsSaid() {
        #expect(name(at(2025, 12, 9), at(2026, 12, 24)).title == "Tuesday 9 December 2025")
        #expect(name(at(2026, 12, 31), at(2027, 1, 1)).title == "Yesterday")
    }

    @Test func oneSecondAroundMidnight() {
        let moment = at(2026, 12, 23, 23, 59, 59)
        #expect(name(moment, at(2026, 12, 23, 23, 59, 59)).title == "Today")
        #expect(name(moment, at(2026, 12, 24, 0, 0, 0)).title == "Yesterday")
    }

    /// 29 March 2026 has 23 hours in Berlin: still one day.
    @Test func aDaylightSavingChange() {
        let now = at(2026, 3, 30, 0, 30)
        #expect(name(at(2026, 3, 29, 0, 30), now).title == "Yesterday")
        #expect(name(at(2026, 3, 28, 23, 30), now).title == "Saturday")
    }

    func moment(_ id: Int, _ at: Date) -> Moment {
        Moment(id: id, by: Person(id: 1, name: "Maya"), at: at, body: .deleted)
    }

    @Test func theFeedSplitsIntoDays() {
        let feed = feedItems([moment(4, at(2026, 12, 24, 0, 0)), moment(3, at(2026, 12, 23, 23, 59)), moment(2, at(2026, 12, 23, 1)), moment(1, at(2026, 12, 9))], calendar: cal)
        #expect(feed.map { $0.moment?.id ?? 0 } == [0, 4, 0, 3, 2, 0, 1])
        #expect(Set(feed.map(\.id)).count == feed.count)
        #expect(feed.filter { $0.moment == nil }.map(\.day) == [at(2026, 12, 24, 0), at(2026, 12, 23, 0), at(2026, 12, 9, 0)])
        #expect(feedItems([], calendar: cal).isEmpty)
    }

    /// On the line the hands stand on 12 and the date turns, also where days lie between.
    @Test func theClocksDateTurnsOnTheLine() {
        let feed = feedItems([moment(2, at(2026, 12, 24, 8)), moment(1, at(2026, 12, 20, 22))], calendar: cal)
        let lines = [at(2026, 12, 20, 0): CGRect(x: 0, y: 180, width: 0, height: 50)]
        let labels = clockLabels(feed, labelYs: [2: 100, 1: 300], lineYs: lines, calendar: cal)
        let above = clockReading(labels: labels, middleY: 179.9)!, below = clockReading(labels: labels, middleY: 180)!
        #expect(cal.component(.day, from: above.day) == 24)
        #expect(cal.component(.day, from: below.day) == 20)
        #expect(cal.component(.hour, from: below.time) == 23 && cal.component(.minute, from: below.time) == 59)
        #expect(clockReading(labels: labels, middleY: 300)?.time == at(2026, 12, 20, 22))
    }
}

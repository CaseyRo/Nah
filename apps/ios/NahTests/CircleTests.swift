import Foundation
import Testing
@testable import Nah

struct CircleTests {
    // Before and after 22:00, so both anchors of day 0 are covered.
    @Test(arguments: [10, 23])
    func mockedCircle(hour: Int) {
        let now = Calendar.current.date(bySettingHour: hour, minute: 0, second: 0, of: .now)!
        let moments = Circle.mocked(now: now).moments
        var kinds = Set<String>()
        for m in moments {
            switch m.body {
            case .text: kinds.insert("text")
            case .photo: kinds.insert("photo")
            case .voice: kinds.insert("voice")
            case .music: kinds.insert("music")
            case .spot: kinds.insert("spot")
            case .deleted: kinds.insert("deleted")
            }
        }
        #expect(kinds.count == 6)
        #expect(zip(moments, moments.dropFirst()).allSatisfy { $0.at > $1.at })
        #expect(moments.allSatisfy { $0.at <= now })
        #expect(moments.filter { if case .voice = $0.body { true } else { false } }.allSatisfy { $0.audio != nil && $0.transcript != nil })
        let arriving = Circle.mocked(now: now).arriving!
        #expect(moments.allSatisfy { $0.at < arriving.at && $0.id != arriving.id } && arriving.place == nil)
        #expect(zip(moments, moments.dropFirst()).contains { $0.at.timeIntervalSince($1.at) > 12 * 3600 })
    }

    @Test func speechIsSeededAndPauses() {
        let a = speechBars(seed: 5, count: 40)
        #expect(a == speechBars(seed: 5, count: 40) && a != speechBars(seed: 6, count: 40))
        #expect(a.allSatisfy { (0.1...1).contains($0) } && a.contains(0.1))
    }
}

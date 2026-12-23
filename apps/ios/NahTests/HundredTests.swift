import Foundation
import Testing
@testable import Nah

struct HundredTests {
    let now = Calendar.current.date(bySettingHour: 23, minute: 0, second: 0, of: .now)!

    @Test func sixIsTheFeedAsItWas() {
        let circle = Circle.mocked(now: now), six = circle.sized(6)
        #expect(six.moments.map(\.id) == circle.moments.map(\.id) && six.moments.map(\.at) == circle.moments.map(\.at))
        #expect(six.moments.map { $0.reactions.count } == circle.moments.map { $0.reactions.count })
        #expect(circle.sized(100).sized(6).moments.map(\.id) == circle.moments.map(\.id))
    }

    @Test func aHundredPost() {
        let circle = Circle.mocked(now: now), full = circle.sized(100)
        let names = circle.members(100).map(\.name)
        #expect(names.count == 100 && Set(names).count == 100)
        #expect((35...45).contains(full.moments.count / 3), "\(full.moments.count)")
        #expect(zip(full.moments, full.moments.dropFirst()).allSatisfy { $0.at >= $1.at })
        #expect(full.moments.allSatisfy { $0.at <= now } && full.moments.allSatisfy { $0.at < circle.arriving!.at })
        #expect(Set(full.moments.map(\.id)).count == full.moments.count)
        #expect(full.moments.map(\.id) == Circle.mocked(now: now).sized(100).moments.map(\.id))
        #expect(full.moments.map(\.at) == Circle.mocked(now: now).sized(100).moments.map(\.at))
        #expect(Set(circle.sized(40).moments.map(\.id)).isSubset(of: full.moments.map(\.id)))
        #expect(circle.sized(9).moments.count > circle.moments.count)
        #expect(full.moments.first { $0.id == 2 }?.reactions.count == 15 && full.moments.first { $0.id == 10 }?.reactions.count == 25)
        #expect(full.moments.first { $0.id == 10 }?.reactions.contains { $0.1 == .sad } == false)
        #expect(Set(full.moments.first { $0.id == 10 }!.reactions.map(\.1)).count == 4)
        let said = full.moments.compactMap { m -> String? in
            let words: String? = switch m.body {
            case .text(_, let words): words
            case .photo(_, let line), .voice(_, let line): line
            default: nil
            }
            return words.map { "\(Calendar.current.component(.day, from: m.at)) \($0)" }
        }
        #expect(Set(said).count == said.count)
    }

    @Test func endingWithAnExtraTakesEverythingOfTheirs() {
        let circle = Circle.mocked(now: now), full = circle.sized(100)
        let chidi = Circle.extras[1], reactor = Circle.extras[2]
        #expect(full.moments.contains { $0.by == chidi } && full.moments.contains { $0.reactions.contains { $0.0 == reactor } })
        let left = full.without(chidi).without(reactor)
        for c in [left, left.sized(6).sized(100)] {
            #expect((c.moments + c.earlier + c.others).allSatisfy { $0.by != chidi && $0.by != reactor && !$0.reactions.contains { $0.0 == reactor } })
            #expect(c.members(100).count == 98 && !c.has(chidi))
        }
    }

    @Test func fromTheFourthReactorTheFootIsOneLine() {
        let full = Circle.mocked(now: now).sized(100)
        let all = full.moments.first { $0.id == 10 }!.reactions
        #expect(ReactorLine(Array(all.prefix(1))) == nil && ReactorLine(Array(all.prefix(3))) == nil)
        let spoken = "Reactions from Ana, Jonas, Lotte and others"
        for (count, kinds) in [(4, [Reaction.smile, .wow, .love]), (5, [.smile, .wow, .love]), (25, [.smile, .wink, .wow, .love])] {
            let line = ReactorLine(Array(all.prefix(count)))!
            #expect(line.faces == all.prefix(min(count, 5)).map(\.0), "\(count)")
            #expect(line.kinds == kinds, "\(count)")
            #expect(line.spoken == spoken && !line.spoken.contains(where: \.isNumber))
        }
    }
}

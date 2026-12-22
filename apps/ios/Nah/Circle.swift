import SwiftUI

struct Person: Identifiable, Hashable {
    let id: Int
    let name: String
    /// An image-asset name; nil means initials.
    var face: String? = nil
}

enum Reaction: CaseIterable { case smile, wink, sad, wow, love }

struct Moment: Identifiable {
    enum Body {
        case text(title: String?, String)
        case photo(image: String, line: String?)
        case voice(seconds: Int, line: String?)
        case music(title: String, artist: String, art: String)
        case deleted
    }

    let id: Int
    let by: Person
    let at: Date
    let body: Body
    var place: String?
    /// A voice moment's audio resource (an m4a in Audio/) and what was said; kept off `Body.voice` so its patterns stay as they are.
    var audio: String? = nil
    /// A posted take is a file in the temporary directory, not a bundle resource; focus plays it before `audio`.
    var audioURL: URL? = nil
    var transcript: String? = nil
    /// A posted photo's picture (`Body.photo` then names no asset), and a posted song's optional short line.
    var picture: UIImage? = nil
    var line: String? = nil
    /// A posted song's links, for focus; `picture` is then its artwork when Apple Music gave it.
    var song: SongLinks? = nil
    var reactions: [(Person, Reaction)] = []
}

struct Circle {
    let me: Person
    let people: [Person]
    let moments: [Moment]  // newest first
    /// What the first pull to refresh brings: newer than every moment above.
    let arriving: Moment

    static func mocked(now: Date) -> Circle {
        let me = Person(id: 0, name: "You", face: "face-you")
        let maya = Person(id: 1, name: "Maya", face: "face-maya"), sam = Person(id: 2, name: "Sam", face: "face-sam"), ana = Person(id: 3, name: "Ana")
        let jonas = Person(id: 4, name: "Jonas", face: "face-jonas"), lotte = Person(id: 5, name: "Lotte", face: "face-lotte"), bram = Person(id: 6, name: "Bram")

        // Day 0 is the latest day that has no moment in the future.
        let cal = Calendar.current
        let today = cal.startOfDay(for: now)
        let day0 = cal.component(.hour, from: now) >= 22 ? today : cal.date(byAdding: .day, value: -1, to: today)!
        func at(_ day: Int, _ h: Int, _ m: Int) -> Date {
            let d = cal.date(byAdding: .day, value: day, to: day0)!
            return cal.date(bySettingHour: h, minute: m, second: 0, of: d)!
        }

        let tenYears = """
        Ten years ago I carried a mattress up four flights of stairs and told myself I would stay a year. \
        The floors still slope toward the window. The radiator knocks every morning like a neighbour who means well. \
        I have painted these walls three times, and each time I picked the same warm white, as if I might get it \
        right eventually. This week I counted the people who have slept on the sofa: eleven, and one cat who \
        stayed longer than all of them. I learned to cook in this kitchen, badly and then less badly. I cried in \
        the hallway when my mother called, and laughed in it when the Wi-Fi finally worked. Nothing here is grand. \
        The light comes in at four in the afternoon and lies across the floor, and for ten years I have stopped \
        whatever I was doing to watch it. I am not leaving. I just wanted to say thank you to a room.
        """

        let anaWords = """
        It's cold this morning, properly cold. The car outside the bakery has frost all over its windscreen, \
        and she drew a little face in it with her mitten. We always say hello to the brown dog at the corner. \
        He knows us now. He waits. Then the crossing guard, in her yellow coat, who says "Morning, you two" \
        like she means it. We hold hands for the big street. Her hand is small and warm. \
        And then the gate, and she runs off without looking back, which is how I know it's a good day. \
        I stand there a minute. Then I walk home, slowly.
        """

        let moments = [
            Moment(id: 1, by: maya, at: at(0, 21, 14), body: .text(title: nil, "Made it home. Snow on the Ku'damm, soup on the stove."), place: "Charlottenburg"),
            Moment(id: 2, by: me, at: at(0, 19, 2), body: .music(title: "Nightswimming", artist: "R.E.M.", art: "cover-nightswimming"), reactions: [(maya, .smile), (sam, .love)]),
            Moment(id: 3, by: sam, at: at(0, 17, 40), body: .photo(image: "photo-pier", line: "Last light on the pier."), place: "Scheveningen"),
            Moment(id: 4, by: maya, at: at(0, 16, 5), body: .deleted),
            Moment(id: 5, by: ana, at: at(0, 14, 30), body: .voice(seconds: 42, line: "The whole walk to school, in forty seconds."), place: "Prenzlauer Berg", audio: "voice-ana", transcript: anaWords),
            Moment(id: 6, by: jonas, at: at(0, 11, 20), body: .text(title: "Ten years in this flat", tenYears)),
            Moment(id: 7, by: lotte, at: at(0, 8, 5), body: .text(title: nil, "First coffee on the balcony since October. Scarf, two jumpers, worth it.")),
            Moment(id: 8, by: bram, at: at(-1, 22, 31), body: .music(title: "Harvest Moon", artist: "Neil Young", art: "cover-harvest-moon")),
            Moment(id: 9, by: ana, at: at(-1, 18, 47), body: .photo(image: "photo-craft", line: "She built it herself. I only held the glue."), place: "Kitchen table"),
            Moment(id: 10, by: me, at: at(-1, 13, 10), body: .text(title: nil, "Passed. First try."), reactions: [(ana, .wow), (jonas, .love), (lotte, .smile)]),
            Moment(id: 11, by: sam, at: at(-1, 9, 15), body: .voice(seconds: 18, line: "Listen to this blackbird."), audio: "voice-sam", transcript: "Listen. That's him. Same branch every morning.\n[a blackbird sings]"),
            Moment(id: 12, by: lotte, at: at(-2, 20, 5), body: .photo(image: "photo-soup", line: "Tuesday soup club, week nine.")),
            Moment(id: 13, by: maya, at: at(-2, 12, 0), body: .text(title: nil, "Told my boss today. It went better than every version I rehearsed.")),
            Moment(id: 14, by: jonas, at: at(-6, 17, 25), body: .text(title: nil, "Flat viewing number fourteen. This one has a window.")),
            Moment(id: 15, by: ana, at: at(-6, 10, 40), body: .music(title: "Lovesong", artist: "The Cure", art: "cover-lovesong")),
        ]
        let arriving = Moment(id: 16, by: sam, at: now, body: .text(title: nil, "Kettle's on. Anyone still up?"))
        return Circle(me: me, people: [me, maya, sam, ana, jonas, lotte, bram], moments: moments, arriving: arriving)
    }
}

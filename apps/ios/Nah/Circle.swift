import SwiftUI

struct Person: Identifiable, Hashable {
    let id: Int
    let name: String
    /// An image-asset name; nil means initials.
    var face: String? = nil
    /// The photo behind the head of their page, an image-asset name; nil means none.
    var header: String? = nil
    /// What they chose to show on their page; nil is "Rather not tell".
    var gender: String? = nil
    var pronouns: String? = nil
    var orientation: String? = nil
    /// Yours from the first run: your own name (on screens you stay "You"), your first moment's words, and pictures that are no asset.
    var called: String? = nil
    var said: String? = nil
    var picture: UIImage? = nil
    var cover: UIImage? = nil

    /// The name on their page and behind their initial.
    var ownName: String { called ?? name }

    /// The page's caption line; nil when all three are declined.
    var about: String? {
        let parts = [gender, pronouns, orientation].compactMap { $0 }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }
}

/// A person's page shows this many moments, and this many more each time it is asked.
nonisolated let pageLength = 5

enum Reaction: CaseIterable { case smile, wink, sad, wow, love }

struct Moment: Identifiable {
    enum Body {
        case text(title: String?, String)
        case photo(image: String, line: String?)
        case voice(seconds: Int, line: String?)
        case music(title: String, artist: String, art: String)
        /// Where someone is, and who is there with them; a short line is `line`.
        case spot(name: String, area: String?, with: [Person])
        case deleted
    }

    let id: Int
    var by: Person
    var at: Date
    var body: Body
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
    var moments: [Moment]  // newest first
    /// What the first pull to refresh brings: newer than every moment above. Nil once its poster's connection ended.
    let arriving: Moment?
    /// Older than the feed: only a person's page shows these. Newest first.
    let earlier: [Moment]
    /// Whose connection ended, so an extra person (below) does not come back.
    var gone: Set<Int> = []
    /// What the extra people shared in the feed's days; `sized` puts in those who are in the circle.
    var others: [Moment] = []
    /// Who invited you, when nobody has posted yet.
    var quietInviter: String?

    /// Everything on one person's page, newest first; `added` is what was posted or pulled since launch.
    func moments(of person: Person, added: [Moment] = []) -> [Moment] {
        (added + moments + earlier).filter { $0.by == person }
    }

    /// Whether the connection still stands; you always have yourself.
    func has(_ person: Person) -> Bool { !gone.contains(person.id) }

    /// The circle once a connection has ended: nothing of theirs is left, their reactions on others' moments and their name at a spot included.
    func without(_ person: Person) -> Circle {
        func kept(_ all: [Moment]) -> [Moment] { all.without(person) }
        return Circle(me: me, people: people.filter { $0 != person }, moments: kept(moments), arriving: arriving.flatMap { kept([$0]).first }, earlier: kept(earlier), gone: gone.union([person.id]), others: kept(others))
    }

    static func mocked(now: Date) -> Circle {
        let me = Person(id: 0, name: "You", face: "face-you", header: "header-you", gender: "Man", pronouns: "he/him")
        let maya = Person(id: 1, name: "Maya", face: "face-maya", header: "header-maya", gender: "Woman", pronouns: "she/her", orientation: "Bisexual")
        let sam = Person(id: 2, name: "Sam", face: "face-sam", header: "header-sam", pronouns: "they/them", orientation: "Queer")
        let ana = Person(id: 3, name: "Ana", pronouns: "she/her")
        let jonas = Person(id: 4, name: "Jonas", face: "face-jonas", header: "header-jonas"), bram = Person(id: 6, name: "Bram")
        let lotte = Person(id: 5, name: "Lotte", face: "face-lotte", gender: "Woman, mostly", orientation: "I fall for people, not for types")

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
            Moment(id: 17, by: sam, at: at(-1, 20, 30), body: .spot(name: "The pier", area: "Scheveningen", with: [me]), line: "Come and find us."),
            Moment(id: 9, by: ana, at: at(-1, 18, 47), body: .photo(image: "photo-craft", line: "She built it herself. I only held the glue."), place: "Kitchen table"),
            Moment(id: 10, by: me, at: at(-1, 13, 10), body: .text(title: nil, "Passed. First try."), reactions: [(ana, .wow), (jonas, .love), (lotte, .smile)]),
            Moment(id: 11, by: sam, at: at(-1, 9, 15), body: .voice(seconds: 18, line: "Listen to this blackbird."), audio: "voice-sam", transcript: "Listen. That's him. Same branch every morning.\n[a blackbird sings]"),
            Moment(id: 12, by: lotte, at: at(-2, 20, 5), body: .photo(image: "photo-soup", line: "Tuesday soup club, week nine.")),
            Moment(id: 13, by: maya, at: at(-2, 12, 0), body: .text(title: nil, "Told my boss today. It went better than every version I rehearsed.")),
            Moment(id: 14, by: jonas, at: at(-6, 17, 25), body: .text(title: nil, "Flat viewing number fourteen. This one has a window.")),
            Moment(id: 15, by: ana, at: at(-6, 10, 40), body: .music(title: "Lovesong", artist: "The Cure", art: "cover-lovesong")),
        ]
        // What each person's page holds beyond the feed. The oldest of each is their first moment, a text: their answer on arriving.
        func text(_ id: Int, _ by: Person, _ day: Int, _ h: Int, _ m: Int, _ words: String, title: String? = nil, place: String? = nil) -> Moment {
            Moment(id: id, by: by, at: at(day, h, m), body: .text(title: title, words), place: place)
        }
        func photo(_ id: Int, _ by: Person, _ day: Int, _ h: Int, _ m: Int, _ image: String, _ line: String, place: String? = nil) -> Moment {
            Moment(id: id, by: by, at: at(day, h, m), body: .photo(image: image, line: line), place: place)
        }
        func song(_ id: Int, _ by: Person, _ day: Int, _ h: Int, _ m: Int, _ title: String, _ artist: String, _ art: String) -> Moment {
            Moment(id: id, by: by, at: at(day, h, m), body: .music(title: title, artist: artist, art: art))
        }
        // The two bundled clips, each with the words that are really said on it.
        func blackbird(_ id: Int, _ by: Person, _ day: Int, _ h: Int, _ m: Int, _ line: String) -> Moment {
            Moment(id: id, by: by, at: at(day, h, m), body: .voice(seconds: 18, line: line), audio: "voice-sam", transcript: "Listen. That's him. Same branch every morning.\n[a blackbird sings]")
        }
        func schoolWalk(_ id: Int, _ by: Person, _ day: Int, _ h: Int, _ m: Int, _ line: String) -> Moment {
            Moment(id: id, by: by, at: at(day, h, m), body: .voice(seconds: 42, line: line), audio: "voice-ana", transcript: anaWords)
        }
        var passedDriving = text(108, me, -64, 16, 30, "Booked the driving test. No going back now.")
        passedDriving.reactions = [(maya, .wow), (ana, .smile)]
        var firstSoup = photo(105, me, -27, 19, 45, "photo-soup", "Made the soup Lotte swears by. She was right.", place: "Home")
        firstSoup.reactions = [(lotte, .love)]
        let morning = """
        Coffee, the neighbour's radio, and for once nowhere to be. I kept thinking of the old flat, where the window \
        only opened a hand's width and we still sat by it every Sunday with our knees touching, pretending it was a \
        terrace. This one has a real door to the outside. I have already dragged a chair through it twice just because I can.
        """
        let older: [Moment] = [
            text(101, maya, -9, 9, 12, morning, title: "The first morning on the balcony"),
            photo(102, maya, -9, 17, 40, "photo-pier", "Walked until the city stopped.", place: "Wannsee"),
            song(103, maya, -23, 22, 10, "Dreams", "Fleetwood Mac", "cover-dreams"),
            blackbird(104, maya, -38, 7, 55, "He followed us to the new place, I'm sure of it."),
            photo(106, maya, -61, 13, 5, "photo-craft", "Paint samples. All of them called some kind of oat."),
            text(107, maya, -96, 20, 30, "That we finally found a flat with a balcony"),
            song(109, me, -12, 8, 15, "Here Comes the Sun", "The Beatles", "cover-here-comes-the-sun"),
            text(110, me, -19, 23, 5, "Stayed up rearranging the bookshelf by where I was when I read them."),
            firstSoup,
            photo(111, me, -41, 18, 20, "photo-pier", "The wind took my hat and I let it have it.", place: "Warnemünde"),
            passedDriving,
            blackbird(112, me, -83, 6, 40, "Awake too early, and then this."),
            text(113, me, -140, 12, 0, "That I want to hear how your days really go."),
            photo(121, sam, -10, 12, 30, "photo-soup", "Lunch at the desk, but make it lovely."),
            text(122, sam, -15, 21, 0, "Called my dad. We talked about tomatoes for an hour and it was the best hour of the week."),
            song(123, sam, -30, 23, 20, "Africa", "Toto", "cover-africa"),
            photo(124, sam, -44, 7, 10, "photo-pier", "Swam. Regretted it for eight seconds."),
            blackbird(125, sam, -58, 6, 50, "Meet my new alarm clock."),
            text(126, sam, -77, 19, 40, "New job starts Monday. I have ironed one shirt and I'm very proud of it."),
            text(127, sam, -118, 17, 15, "That the sea is twenty minutes from my door"),
            song(131, ana, -17, 20, 45, "Here Comes the Sun", "The Beatles", "cover-here-comes-the-sun"),
            schoolWalk(132, ana, -52, 8, 20, "Our walk, for when you miss the neighbourhood."),
            text(133, ana, -105, 21, 30, "That she lost her first tooth and put it in my coat pocket"),
            Moment(id: 144, by: jonas, at: at(-8, 14, 0), body: .spot(name: "Volkspark Rehberge", area: "Wedding, Berlin", with: [maya, lotte])),
            photo(141, jonas, -21, 19, 0, "photo-craft", "Built a shelf. It is nearly level."),
            song(142, jonas, -49, 22, 35, "Take On Me", "a-ha", "cover-take-on-me"),
            text(143, jonas, -88, 13, 25, "That I'm looking for a window that gets the afternoon"),
            text(151, lotte, -14, 9, 5, "Seven of us for soup club. We ran out of bowls and used the mugs."),
            song(152, lotte, -35, 18, 10, "Bohemian Rhapsody", "Queen", "cover-bohemian-rhapsody"),
            text(153, lotte, -112, 20, 0, "That there is always a pot on, so come by"),
            photo(161, bram, -13, 16, 20, "photo-pier", "Low tide. Nobody for a mile."),
            blackbird(162, bram, -33, 7, 30, "Somebody is pleased about the morning."),
            text(163, bram, -67, 22, 50, "Night shift done. The bakery on the corner let me in early."),
            text(164, bram, -125, 11, 45, "That I still can't whistle, and I've stopped pretending"),
        ]
        // The extras' one first moment each: pages only, never the feed.
        let firsts = extras.enumerated().map { i, p in text(201 + i, p, -150 - i, 12, 0, firstLines[i % firstLines.count]) }
        var (feed, past) = (moments, (older + firsts).sorted { $0.at > $1.at })
        #if DEBUG
        // `-demoReacted 105`: that moment of yours gets five reactions, so the one line can be tried on a photo or a voice.
        let reacted = UserDefaults.standard.integer(forKey: "demoReacted")
        func demo(_ m: Moment) -> Moment {
            var m = m
            if m.id == reacted { m.reactions = [(maya, .smile), (sam, .love), (ana, .wow), (jonas, .love), (lotte, .smile)] }
            return m
        }
        (feed, past) = (feed.map(demo), past.map(demo))
        #endif
        let arriving = Moment(id: 16, by: sam, at: now, body: .text(title: nil, "Kettle's on. Anyone still up?"))
        return Circle(me: me, people: [me, maya, sam, ana, jonas, lotte, bram], moments: feed, arriving: arriving, earlier: past,
                      others: Self.hundred(at: at, walk: anaWords))
    }
}

// shortcut: extra people so Your circle can be tried past six; goes when real circles arrive.
extension Circle {
    /// In the order they join: the first six make twelve, the seventh is the thirteenth; all 94 make a hundred.
    static let extras: [Person] = [
        ("Ada", nil), ("Chidi", "chidi"), ("Greta", "greta"), ("Thiago", "thiago"), ("Emil", nil), ("Hanna", nil),
        ("Leila", "leila"), ("Kwame", "kwame"), ("Mei", nil), ("Yusuf", "yusuf"), ("Daan", nil), ("Rosa", "rosa"),
        ("Ines", nil), ("Lakshmi", "lakshmi"), ("Finn", nil), ("Carla", "carla"), ("Elif", nil), ("Ingrid", "ingrid"),
        ("Noor", nil), ("Kenji", nil), ("Aroha", nil), ("Mateo", nil), ("Zanele", nil), ("Arjun", nil), ("Siobhan", nil), ("Tomasz", nil),
        ("Yara", nil), ("Hiro", nil), ("Amara", nil), ("Nils", nil), ("Farid", nil), ("Oluwaseun", nil), ("Anh", nil), ("Paz", nil),
        ("Bich", "bich"), ("Jean-Baptiste", nil), ("Soo-jin", "soojin"), ("Camille", "camille"), ("María José", nil), ("Rafael", "rafael"),
        ("Anand", "anand"), ("Oluwadamilare", nil), ("Dariush", "dariush"), ("Andrés", "andres"), ("Aleksandra", nil), ("Paolo", "paolo"),
        ("Wei", "wei"), ("Priya", nil), ("Julio", "julio"), ("Adaeze", "adaeze"), ("Hamza", nil), ("Marisol", "marisol"),
        ("Thandiwe", "thandiwe"), ("Ottilie", nil), ("Nur Aisyah", "aisyah"), ("Amira", "amira"), ("Kofi", nil), ("Siti", "siti"),
        ("Fatima", "fatima"), ("Saoirse", nil), ("Trudi", "trudi"), ("Anne-Marie", "annemarie"), ("Benedikt", nil), ("Li Na", "lina"),
        ("Haruka", "haruka"), ("Xochitl", nil), ("Kiran", "kiran"), ("Babajide", "babajide"), ("Ren", nil), ("Omar", "omar"),
        ("Luca", "luca"), ("Mikael", nil), ("Diego", "diego"), ("Noa", "noa"), ("Zsófia", nil), ("Chiamaka", "chiamaka"),
        ("Nia", "nia"), ("Idris", nil), ("Margarethe", "margarethe"), ("Solveig", "solveig"), ("Aiyana", nil), ("Henriette", "henriette"),
        ("Bao", "bao"), ("Pieter", nil), ("Torsten", "torsten"), ("Freya", "freya"), ("Lucia", nil), ("Theo", nil),
        ("Nadia", nil), ("Ibrahim", nil), ("Kaia", nil), ("Stellan", nil), ("Rukhsana", nil), ("Ji-ho", nil),
    ].enumerated().map { i, p in Person(id: 100 + i, name: p.0, face: p.1.map { "face-\($0)" }) }

    private static let firstLines = [
        "That I still make too much soup", "That the plants are all alive, mostly", "That I moved, and there is a spare bed",
        "That I want to walk more, come along", "That I finally learned to swim", "That I think of you on Sundays",
    ]

    /// Everyone in a circle of `size`, without you, in order of name.
    func members(_ size: Int) -> [Person] {
        (people.filter { $0 != me } + Self.extras.prefix(max(0, size - 6)).filter { !gone.contains($0.id) })
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }
}

extension [Moment] {
    /// These moments with nothing of `person` in them.
    func without(_ person: Person) -> [Moment] {
        filter { $0.by != person }.map {
            var m = $0
            m.reactions.removeAll { $0.0 == person }
            if case .spot(let name, let area, let with) = m.body { m.body = .spot(name: name, area: area, with: with.filter { $0 != person }) }
            return m
        }
    }
}

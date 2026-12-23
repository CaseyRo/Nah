import Foundation

// shortcut: a mocked day for the extra people, to see a circle of a hundred; goes when real circles arrive.
extension Circle {
    /// The circle at `size`: whoever of the extra people is in it posts and reacts too. Six is the mock as it was.
    func sized(_ size: Int) -> Circle {
        let joined = Set(Self.extras.prefix(max(0, size - 6)).map(\.id)).subtracting(gone)
        var circle = self
        circle.moments = (moments.filter { $0.by.id < 100 } + others.filter { joined.contains($0.by.id) })
            .map { m in
                var m = m
                m.reactions.removeAll { $0.0.id >= 100 }
                let faces: [Reaction] = m.id == 10 ? [.love, .wow, .smile, .wink, .love] : Reaction.allCases  // 10 is good news; five, as its people step by four
                m.reactions += (Self.crowd[m.id] ?? []).map { (Self.extras[$0], faces[$0 % faces.count]) }.filter { joined.contains($0.0.id) }
                return m
            }
            .sorted { $0.at > $1.at }
        return circle
    }

    /// Which extra people react to your two moments, by their place in `extras`: with yours from the six, 15 and 25 at a hundred.
    private static let crowd: [Int: [Int]] = [2: (0..<13).map { $0 * 7 + 2 }, 10: (0..<22).map { $0 * 4 + 1 }]

    /// Three days of the extra people's moments, the same every launch and for every size: person by person, so a smaller circle is a part of a bigger one.
    static func hundred(at: (Int, Int, Int) -> Date, walk: String) -> [Moment] {
        /// A day's hours: full in the morning and the evening, one in the night.
        let hours = [2, 6, 6, 7, 7, 7, 7, 7, 8, 8, 8, 8, 8, 8, 9, 9, 9, 10, 11, 12, 12, 13, 14, 15, 16, 17, 17, 18, 18, 18, 18, 19, 19, 19, 19, 20, 20, 20, 21, 21, 21]
        let kinds = Array("tptstptvtptstpdtptvt")  // text, photo, song, voice, deleted
        let places = ["Neukölln", "Kreuzberg", "Wedding", "Home", "Tempelhof", "Potsdam", "On the train"]
        var n = 0, onDay = [0, 0, 0], used: [Character: Int] = [:], moments: [Moment] = []
        for (i, person) in Self.extras.enumerated() {
            // Over three days: a few post twice a day, many nothing at all.
            let count = i % 31 == 1 ? 6 : [2, 1, 1, 2, 0, 1, 0, 3, 0, 1, 0, 2][i % 12]
            for k in 0..<count {
                let day = (i + k) % 3, kind = kinds[n % kinds.count], nth = used[kind, default: 0]
                let time = at(-day, hours[onDay[day] * 17 % hours.count], (n * 37 + 11) % 60)
                var audio: String?, transcript: String?
                let body: Moment.Body
                switch kind {
                case "p":
                    let (image, line) = Self.photos[nth % Self.photos.count]
                    body = .photo(image: "photo-\(image)", line: line)
                case "s":
                    let (title, artist, art) = Self.songs[nth % Self.songs.count]
                    body = .music(title: title, artist: artist, art: "cover-\(art)")
                case "v":
                    let bird = nth % 2 == 0
                    body = .voice(seconds: bird ? 18 : 42, line: Self.voices[nth % Self.voices.count])
                    (audio, transcript) = bird ? ("voice-sam", "Listen. That's him. Same branch every morning.\n[a blackbird sings]") : ("voice-ana", walk)
                case "d":
                    body = .deleted
                default:
                    let (title, words) = Self.texts[nth % Self.texts.count]
                    body = .text(title: title, words)
                }
                var moment = Moment(id: 1000 + n, by: person, at: time, body: body, audio: audio, transcript: transcript)
                if n % 4 == 0, kind != "d" { moment.place = places[n / 4 % places.count] }
                moments.append(moment)
                used[kind] = nth + 1
                onDay[day] += 1
                n += 1
            }
        }
        return moments.sorted { $0.at > $1.at }
    }

    private static let songs = [
        ("Nightswimming", "R.E.M.", "nightswimming"), ("Harvest Moon", "Neil Young", "harvest-moon"), ("Lovesong", "The Cure", "lovesong"),
        ("Dreams", "Fleetwood Mac", "dreams"), ("Here Comes the Sun", "The Beatles", "here-comes-the-sun"), ("Africa", "Toto", "africa"),
        ("Take On Me", "a-ha", "take-on-me"), ("Bohemian Rhapsody", "Queen", "bohemian-rhapsody"),
    ]

    private static let voices = [
        "He's back on the roof.", "Walking and talking, as promised.", "You have to hear this one.", "Our walk, such as it was.",
        "The bird has opinions today.", "Thought of you at the gate.", "Morning, from the window.", "Too good to type.",
        "This is what woke me.", "A minute of my commute.", "He does requests now.", "Saying it is easier.",
    ]

    private static let photos = [
        ("kitchen", "The table is finally clear. Come and mess it up."), ("veg", "The market had opinions and I bought all of them."),
        ("lake", "Nobody else up. Just the lake and me."), ("train", "Three hours of this and I don't mind one of them."),
        ("cat", "She has taken the desk. I work from the floor now."), ("dogs", "They have known each other four minutes."),
        ("hills", "Worth every complaint on the way up."), ("pottery", "Bowl number six. This one might hold soup."),
        ("bread", "Sunday dough. My wrists will hear about it."), ("plants", "Everyone on the windowsill survived the week."),
        ("soup", "Lentils again, and no apologies."), ("craft", "An hour of glue for one very small chair."), ("pier", "Went the long way home."),
        ("kitchen", "Dad's pans, my stove. It feels right."), ("veg", "First haul from the allotment."), ("lake", "Cold enough to see my breath."),
        ("train", "On my way to see my sister."), ("cat", "Supervising, as usual."), ("dogs", "The park was busy being happy."),
        ("hills", "The phone had no signal and that was the best part."), ("pottery", "Hands full of clay, head empty. Lovely."),
        ("bread", "Teaching myself my grandmother's loaf."), ("plants", "The spider plant has had babies. Who wants one?"),
        ("soup", "Too much for one. Knock if you're near."), ("craft", "Fixed it. Do not look at the back."), ("pier", "Wind, gulls, nothing else."),
        ("kitchen", "Moving day minus one, last breakfast here."), ("lake", "Same spot as last year."), ("hills", "Lunch at the top, one squashed sandwich."),
        ("cat", "He let me stay."), ("bread", "It rose. I am as surprised as you."), ("train", "Window seat, both ways."),
        ("veg", "Cooking for nine and only slightly worried."), ("plants", "New cutting, fingers crossed."),
    ]

    /// Sixty and more, each said once in three days.
    private static let texts: [(String?, String)] = [
        (nil, "Holiday starts now. Don't ask me anything with a deadline."), (nil, "Slept nine hours. I'm a new person, say hello."),
        (nil, "My mum has discovered voice notes. Send help, or snacks."), ("The long way round", "I missed the bus this morning and was cross for about a minute. Then I walked, past the school and the flower stall and the man who is always fixing the same moped, and I arrived late and happy. I had forgotten that the city is there when you go slowly. I might miss the bus on purpose on Friday."),
        (nil, "Snow forecast. I have soup, candles and no plans."), (nil, "Got the job. I keep reading the mail again."),
        (nil, "Lost at cards to a nine-year-old. Twice."), (nil, "The radiator works. I repeat, the radiator works."),
        (nil, "Ran to the canal and back. Mostly ran."), (nil, "Anyone want half a cake? It's a good half."),
        (nil, "Bought the ugly lamp. I love the ugly lamp."), (nil, "Finished the book and now the flat feels empty."),
        (nil, "Quiet day. I liked it."), (nil, "Fixed the bike chain all by myself. Look at these hands."),
        (nil, "He said yes to the second date."), (nil, "The neighbours are learning the trumpet. All of them, it seems."),
        (nil, "Called my brother for no reason. Good call."), (nil, "First mandarins of the winter. Smells like school."),
        (nil, "Passed the exam I didn't tell anyone about."), ("What the garden did", "I did nothing to the allotment for a month, on account of the rain and on account of me. Today I went expecting ruin and found kale up to my knee, one enormous pumpkin and a hedgehog who clearly thinks the place is his. I sat on the upturned bucket until my feet went numb. Some things carry on kindly without us."),
        (nil, "Off my feet with a cold. Tell me something nice."), (nil, "Found a tenner in my winter coat. Past me is generous."),
        (nil, "The heating man came and stayed for tea."), (nil, "Dentist done. I was very brave, ask anyone."),
        (nil, "It's my Friday today. Don't correct me."), (nil, "Tried the new Syrian place. Go. Take me with you."),
        (nil, "My tomato plant has one tomato. In December. Hero."), (nil, "Talked to the fox again. Still no reply."),
        (nil, "Six months without smoking, this morning."), (nil, "Power cut on our street. Everyone's out with candles."),
        (nil, "Wrote to an old friend. Properly, on paper."), (nil, "I have opinions about oat milk now. It happened."),
        (nil, "Choir was flat and glorious."), (nil, "Handed in the thesis. Sleeping until spring."),
        (nil, "The little one said her first whole sentence. It was 'no, mine'."), (nil, "Cycled home with the wind for once."),
        (nil, "Someone on the U8 was reading my favourite book. Nearly said."), (nil, "Learned to fold dumplings. Forty ugly ones, all eaten."),
        (nil, "Burnt the rice, ate it anyway, no regrets."), (nil, "Three interviews, one blister, good feeling."),
        (nil, "Made peace with the landlord. Shook hands and everything."), ("A year since", "A year ago today I arrived with two bags and a phone at four percent. I did not know which side the bus stopped on. Now the woman at the kiosk asks after my knee. I wanted to tell you, because several of you carried boxes, answered at midnight and fed me when I pretended I had eaten. Thank you. The bags are still under the bed, just in case, but I haven't looked at them since June."),
        (nil, "Swam in the lake. Can't feel my ears."), (nil, "The office plant is mine now. Long story."),
        (nil, "Grandpa beat me at chess from a hospital bed. He's fine."), (nil, "Rain on the roof and nowhere to be."),
        (nil, "My knee says winter. The calendar agrees."), (nil, "Booked the flights. I'm coming in April."),
        (nil, "Late one at the workshop, sawdust everywhere."), (nil, "Spare ticket for Saturday. First to ask."),
        (nil, "The cat came back after two days, offended."), (nil, "Early walk. Frost on every parked car."),
        (nil, "Did my taxes. Bring me a medal."), (nil, "The lift is broken. Five floors, two crates, one me."),
        (nil, "Heard our song in the supermarket and just stood there."), (nil, "Night shift again. The streets are all mine."),
        (nil, "Scan was clear. Breathing again."), (nil, "Quit the thing that made Sundays heavy."),
        ("On being fed", "My upstairs neighbour is seventy-eight and has decided I am too thin. Every Thursday there is a pot outside my door, still warm, with a note that says only the day of the week. I have tried paying, I have tried refusing, I have tried baking back, which she corrected. Tonight it was barley and dill. I ate it standing up in my coat, and I think I understand now that the thing to do is give her the pot back washed and say it was good."),
        (nil, "The baker remembered my order. I live here now."), (nil, "Made the bed. Small victory, taking it."),
        (nil, "The sky did something pink over the tracks."), (nil, "Found the recipe in her handwriting."),
        (nil, "New glasses. Trees have leaves again."), (nil, "Nobody cancelled. A miracle of a dinner."),
        (nil, "I'm the person with the drill now, apparently."), (nil, "Home for the holidays. My old bed is tiny."),
        (nil, "Finally said sorry. Should have months ago."), (nil, "Kids asleep. I'm eating their chocolate."),
        (nil, "The sourdough has a name. It's Gerald."), (nil, "Band practice survived a broken amp."),
        (nil, "Sat in the sun for ten minutes. Doctor's orders, mine."), (nil, "Anyone up? Can't sleep, not sad, just awake."),
    ]
}

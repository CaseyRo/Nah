import SwiftUI
import UIKit

/// One of the three questions about you. Never asked is nil, which is not the same as declined.
nonisolated enum Answer: Codable, Equatable {
    case chosen(String), own(String), declined

    /// What stands on your page.
    var shown: String? {
        switch self { case .chosen(let s), .own(let s): s; case .declined: nil }
    }

    /// Something to continue with.
    var isGiven: Bool { if case .own(let s) = self { !s.trimmed.isEmpty } else { true } }
}

/// Suggested from the gender; nothing after your own words or "Rather not tell".
nonisolated func suggestedPronouns(for gender: Answer?) -> Answer? {
    switch gender {
    case .chosen("Woman"): .chosen("she/her")
    case .chosen("Man"): .chosen("he/him")
    case .chosen("Non-binary"): .chosen("they/them")
    default: nil
    }
}

extension String {
    /// Trimmed and cut at the limit: a fast typist can get past the field's own stop.
    nonisolated func taken(_ limit: Int) -> String { String(trimmed.prefix(limit)).trimmed }
}

nonisolated enum ProfileLimit {
    static let name = 50, ownWords = 40, words = 2000
    static let face: CGFloat = 600, header: CGFloat = 2000
}

/// Where the first run is. `done` is also the flag that it is over.
nonisolated enum Step: Int, Codable {
    case invited, name, gender, pronouns, orientation, beat, question, photo, done
    var back: Step? { (.name ... .orientation).contains(self) ? Step(rawValue: rawValue - 1) : nil }
    /// Where leaving the app and coming back lands: the slow beat is not played twice.
    var resumed: Step { self == .beat ? .question : self }
}

extension Step: Comparable {
    nonisolated static func < (a: Step, b: Step) -> Bool { a.rawValue < b.rawValue }
}

/// Who you are (kept on this phone only, never sent or logged): your answers, your pictures, your first moment and where the first run is.
nonisolated struct Profile: Codable, Equatable {
    var step = Step.invited
    var name = ""
    var gender: Answer?
    var pronouns: Answer?
    var orientation: Answer?
    /// You picked the pronouns yourself, so a changed gender leaves them alone.
    var ownPronouns = false
    /// The first moment.
    var words = ""
    var at: Date?
    /// Kept as two JPEGs beside the JSON.
    var face: UIImage?
    var header: UIImage?

    private enum CodingKeys: String, CodingKey { case step, name, gender, pronouns, orientation, ownPronouns, words, at }

    mutating func suggestPronouns() {
        if !ownPronouns { pronouns = suggestedPronouns(for: gender) }
    }

    /// What going back from a question in Edit keeps: a valid answer, else the one before.
    func settled(from before: Profile) -> Profile {
        var p = self
        let typed = name.taken(ProfileLimit.name)
        p.name = typed.isEmpty ? before.name : typed
        for answer in [\Profile.gender, \.pronouns, \.orientation] {
            if p[keyPath: answer]?.isGiven == false { p[keyPath: answer] = before[keyPath: answer] }
            else if case .own(let words) = p[keyPath: answer] { p[keyPath: answer] = .own(words.taken(ProfileLimit.ownWords)) }
        }
        return p
    }
}

extension Profile {
    /// Without a first run, you as the mock has you.
    init(_ me: Person) {
        self.init(step: .done, name: me.ownName, gender: me.gender.map(Answer.chosen), pronouns: me.pronouns.map(Answer.chosen),
                  orientation: me.orientation.map(Answer.chosen), face: me.face.flatMap { UIImage(named: $0) }, header: me.header.flatMap { UIImage(named: $0) })
    }

    /// The first run once more: your answers in place, the real question empty.
    var again: Profile {
        var p = self
        (p.step, p.words, p.at) = (.invited, "", nil)
        // Not what the gender suggests, as after a change in Edit: passing the gender again must not replace them.
        if p.pronouns != nil, p.pronouns != suggestedPronouns(for: p.gender) { p.ownPronouns = true }
        return p
    }
}

/// An installation is new when its data is about as old as the app's bundle. An update brings a new bundle to old data.
nonisolated func isNewInstallation(data: Date?, bundle: Date?) -> Bool {
    guard let data, let bundle else { return false }  // unsure: someone who has the app must not meet the first run
    return bundle.timeIntervalSince(data) < 600
}

extension UIImage {
    /// At most `long` pixels on the long side, cut to the centred square first for a face.
    nonisolated func fitted(_ long: CGFloat, square: Bool = false) -> UIImage {
        let side = min(pixels.width, pixels.height)
        let part = square ? CGSize(width: side, height: side) : pixels
        let scale = min(1, long / max(part.width, part.height))
        let size = CGSize(width: (part.width * scale).rounded(), height: (part.height * scale).rounded())
        let format = UIGraphicsImageRendererFormat()
        (format.scale, format.opaque, format.preferredRange) = (1, true, .standard)
        return UIGraphicsImageRenderer(size: size, format: format).image { _ in
            let drawn = CGSize(width: pixels.width * scale, height: pixels.height * scale)
            draw(in: CGRect(origin: CGPoint(x: (size.width - drawn.width) / 2, y: (size.height - drawn.height) / 2), size: drawn))
        }
    }
}

/// One JSON file and two JPEGs in Application Support, with complete file protection and left out of backups: the answers are sensitive.
nonisolated struct ProfileStore {
    var folder = URL.applicationSupportDirectory.appending(path: "profile", directoryHint: .isDirectory)
    private var json: URL { folder.appending(path: "profile.json") }
    var exists: Bool { FileManager.default.fileExists(atPath: json.path) }
    /// There, but not to be read: the phone is still locked.
    var unreadable: Bool { exists && (try? Data(contentsOf: json)) == nil }

    func load() -> Profile? {
        guard let data = try? Data(contentsOf: json), var profile = try? JSONDecoder().decode(Profile.self, from: data) else { return nil }
        profile.face = UIImage(contentsOfFile: folder.appending(path: "face.jpg").path)
        profile.header = UIImage(contentsOfFile: folder.appending(path: "header.jpg").path)
        return profile
    }

    /// The answers only: the pictures are written when they change.
    func save(_ profile: Profile) {
        guard let data = try? JSONEncoder().encode(profile) else { return }
        write(data, to: json)
    }

    func savePictures(_ profile: Profile) {
        for (file, image, long) in [("face.jpg", profile.face, ProfileLimit.face), ("header.jpg", profile.header, ProfileLimit.header)] {
            let url = folder.appending(path: file)
            if let data = image?.fitted(long, square: file == "face.jpg").jpegData(compressionQuality: 0.85) { write(data, to: url) }
            else { try? FileManager.default.removeItem(at: url) }
        }
    }

    private func write(_ data: Data, to url: URL) {
        var folder = folder
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true, attributes: [.protectionKey: FileProtectionType.complete])
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try? folder.setResourceValues(values)
        try? data.write(to: url, options: [.atomic, .completeFileProtection])
    }

    /// The first run gone through again, beside your profile, which stays as it is until you arrive.
    // shortcut: goes with the prototype, as "See the first run again" does.
    var again: ProfileStore { ProfileStore(folder: folder.appending(path: "again", directoryHint: .isDirectory)) }

    /// `profile` is you now, and a run begun again is over.
    func replace(with profile: Profile) {
        save(profile)
        savePictures(profile)
        try? FileManager.default.removeItem(at: again.folder)
    }

    /// At launch: your profile once the first run is done, or the first run still to be gone through.
    /// DEBUG builds do either only with `-firstRun YES`, so that no test, still or recording meets it by accident.
    func launch() -> (profile: Profile?, firstRun: Profile?) {
        #if DEBUG
        let defaults = UserDefaults.standard
        guard defaults.bool(forKey: "firstRun") else { return (nil, nil) }
        if defaults.bool(forKey: "firstRunReset") { try? FileManager.default.removeItem(at: folder) }
        if defaults.object(forKey: "firstRunStep") != nil, let step = Step(rawValue: defaults.integer(forKey: "firstRunStep")) {  // for stills
            var demo = Profile(step: step, name: "Kim", gender: .chosen("Non-binary"), pronouns: .chosen("they/them"), orientation: .declined,
                               words: "That I start the new job on Monday, and I'm scared and happy.", at: .now)
            demo.face = defaults.string(forKey: "demoFace").flatMap { UIImage(named: $0) }
            demo.header = defaults.string(forKey: "demoHeader").flatMap { UIImage(named: $0) }
            save(demo)
            savePictures(demo)
        }
        #endif
        if exists {
            guard var saved = load() else { return (nil, nil) }  // unreadable: nothing is overwritten
            if saved.step == .done {
                var run = again.load()
                if let step = run?.step { run?.step = step.resumed }
                return (saved, run)
            }
            saved.step = saved.step.resumed
            return (nil, saved)
        }
        #if !DEBUG
        // The bundle's own folder is made on installing and updating; the files inside can carry the archive's dates.
        let made = { (url: URL) in try? url.resourceValues(forKeys: [.creationDateKey]).creationDate }
        let bundle = [made(Bundle.main.bundleURL), made(Bundle.main.bundleURL.deletingLastPathComponent())].compactMap { $0 }.max()
        guard isNewInstallation(data: made(URL.documentsDirectory), bundle: bundle) else { return (nil, nil) }
        #endif
        let new = Profile()
        save(new)  // begun: an update halfway through does not end it
        return (nil, new)
    }
}

extension Circle {
    /// The mock with you as your profile says: your Person everywhere it occurs, and your first moment in the place of the mock's own.
    /// `arriving`: you have only just come, so your older mocked moments are not there.
    func with(_ profile: Profile, arriving new: Bool = false) -> Circle {
        var you = me
        (you.called, you.said, you.picture, you.cover, you.face, you.header) = (profile.name.trimmed, profile.words.isEmpty ? nil : profile.words, profile.face, profile.header, nil, nil)
        (you.gender, you.pronouns, you.orientation) = (profile.gender?.shown, profile.pronouns?.shown, profile.orientation?.shown)
        // Applied again, as after Edit, your first moment is there already.
        let insert = profile.at != nil && (new || !(moments + earlier).contains { $0.id == Moment.firstID })
        let mine = (moments + earlier).filter { $0.by == me }.sorted { $0.at > $1.at }.map(\.id)
        let dropped = Set(insert ? mine.suffix(new ? .max : 1) : [])
        var next = Circle(me: you, people: people.map { $0 == me ? you : $0 }, moments: [], arriving: nil, earlier: [], gone: gone)
        func kept(_ all: [Moment]) -> [Moment] { all.filter { !dropped.contains($0.id) }.map(next.yours) }
        var feed = kept(moments), past = kept(earlier)
        if insert, let at = profile.at {
            let first = Moment(id: Moment.firstID, by: you, at: at, body: .text(title: nil, profile.words))
            if at >= feed.last?.at ?? .distantPast { feed = (feed + [first]).sorted { $0.at > $1.at } }
            else { past = (past + [first]).sorted { $0.at > $1.at } }
        }
        next = Circle(me: you, people: next.people, moments: feed, arriving: arriving.map(next.yours), earlier: past, gone: gone, others: others.map(next.yours))
        return next
    }

    /// `m` with you as you are now, as its poster, among its reactions and at its spot.
    func yours(_ m: Moment) -> Moment {
        var m = m
        if m.by.id == me.id { m.by = me }
        m.reactions = m.reactions.map { ($0.0.id == me.id ? me : $0.0, $0.1) }
        if case .spot(let name, let area, let with) = m.body { m.body = .spot(name: name, area: area, with: with.map { $0.id == me.id ? me : $0 }) }
        return m
    }

    /// The arrival when nobody has posted: only your moment, and the line that says so.
    func quiet(inviter: String) -> Circle {
        var circle = Circle(me: me, people: people, moments: moments.filter { $0.by == me }, arriving: nil, earlier: [], gone: gone)
        circle.quietInviter = inviter
        return circle
    }
}

extension Moment {
    nonisolated static let firstID = 90
}

/// The quote under a name: their first moment, from their second one on. `moments` is all of theirs, newest first.
func quote(of person: Person, moments: [Moment]) -> String? {
    guard moments.count > 1 else { return nil }
    if let said = person.said { return said }
    if case .text(_, let words) = moments.last?.body { return words }
    return nil
}

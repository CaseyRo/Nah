import PhotosUI
import SwiftUI

/// What a person may write (the moments spec). Nothing here is ever shown as a counter.
nonisolated enum Limit {
    static let text = 10_000, title = 100, line = 140
    /// A voice moment's length in seconds.
    static let voice = 60
    /// The spec names no limit for a place; a place is a few words.
    static let place = 60
    /// A spot's typed name.
    static let spot = 80
}

extension String {
    nonisolated var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }
    var nilIfEmpty: String? { isEmpty ? nil : self }
}

/// What an edit makes of a place, which has no line breaks: a lone or trailing one is Return and ends it, one inside pasted text is a space.
nonisolated func placeEdit(_ new: String, from old: String) -> (place: String, done: Bool) {
    guard new.contains(where: \.isNewline) else { return (new, false) }
    if new.filter({ !$0.isNewline }) == old { return (old, true) }
    return (new.split(whereSeparator: \.isNewline).joined(separator: " "), new.last?.isNewline == true)
}

/// A moment being composed. Nothing is kept: closing the sheet drops it.
struct Draft {
    let kind: MomentKind
    // Over the limit the text stops growing: whatever would go past it is cut off.
    var title = "" { didSet { if title.count > Limit.title { title = String(title.prefix(Limit.title)) } } }
    var text = "" { didSet { if text.count > Limit.text { text = String(text.prefix(Limit.text)) } } }
    var line = "" { didSet { if line.count > Limit.line { line = String(line.prefix(Limit.line)) } } }
    var place = "" {
        didSet {
            if place != oldValue { placeIsTheirs = true }
            if place.count > Limit.place { place = String(place.prefix(Limit.place)) }
        }
    }
    /// The person typed, changed or cleared the place, so the phone's location no longer fills it.
    private(set) var placeIsTheirs = false
    /// The picked photo at up to 3000px; cropping never changes it.
    var photo: UIImage? { didSet { (crop, cropped, original) = (nil, nil, nil) } }
    /// The picked file, which a crop is cut from. Set after `photo`.
    var original: Data?
    private(set) var crop: Crop?
    private(set) var cropped: UIImage?
    var song: SongLinks?
    var take: Take?
    /// What is typed in the spot's field; typing lets the chosen spot go, as it is no longer what the list shows.
    var query = "" {
        didSet {
            if query.count > Limit.spot { query = String(query.prefix(Limit.spot)) }
            if query != oldValue { spot = nil }
        }
    }
    var spot: Spot?
    /// Who is at the spot with you.
    var with: [Person] = []

    /// Post is on only when there is something to post.
    var canPost: Bool {
        switch kind {
        case .text: !text.trimmed.isEmpty
        case .photo: photo != nil
        case .spot: spot != nil
        case .audio: take != nil || song != nil
        }
    }

    mutating func toggle(_ person: Person) {
        if with.contains(person) { with.removeAll { $0 == person } } else { with.append(person) }
    }

    mutating func apply(_ new: Crop, cut: UIImage) { (crop, cropped) = (new, cut) }

    /// A late look-up may only replace the song it was asked for.
    mutating func found(_ links: SongLinks, for asked: SongLinks) {
        if song?.cover == asked.cover, song?.title == asked.title, song?.artist == asked.artist { song = links }
    }

    /// Nothing entered: closing needs no question. A place the phone filled in is not something entered.
    var isEmpty: Bool { [title, text, line, query, placeIsTheirs ? place : ""].allSatisfy(\.isEmpty) && photo == nil && song == nil && take == nil && spot == nil && with.isEmpty }

    /// The phone's own answer to where the person is; it never replaces theirs.
    mutating func locate(_ name: String) {
        guard !placeIsTheirs else { return }
        place = name
        placeIsTheirs = false
    }

    func moment(id: Int, by: Person, at: Date) -> Moment? {
        guard canPost else { return nil }
        let place = place.trimmed.nilIfEmpty, line = line.trimmed.nilIfEmpty
        switch kind {
        case .text: return Moment(id: id, by: by, at: at, body: .text(title: title.trimmed.nilIfEmpty, text.trimmed), place: place)
        case .photo: return Moment(id: id, by: by, at: at, body: .photo(image: "posted", line: line), place: place, picture: cropped ?? photo)
        case .spot: return spot.map { Moment(id: id, by: by, at: at, body: .spot(name: $0.name, area: $0.area, with: with), line: line) }  // a spot is its own place
        case .audio:
            if let take { return Moment(id: id, by: by, at: at, body: .voice(seconds: take.seconds, line: line), place: place, audioURL: take.url, transcript: take.transcript) }
            return song.map { Moment(id: id, by: by, at: at, body: .music(title: $0.title, artist: $0.artist, art: $0.cover), place: place, picture: $0.art, line: line, song: $0) }
        }
    }
}

/// What a + choice opens: a sheet, and for text the full screen with the status bar kept (HIG hides it only for media). Mocked: posting hands the moment back to the feed and sends nothing.
struct Composer: View {
    let kind: MomentKind
    let me: Person
    /// Your circle, for who is with you at a spot.
    let people: [Person]
    let onPost: (Moment) -> Void
    let onClose: () -> Void

    @State private var draft: Draft
    @State private var asking = false
    @State private var picked: PhotosPickerItem?  // nil again once loaded, so it says whether a photo is on its way
    @State private var pickFailed = false
    @State private var lookUp: Task<Void, Never>?
    @State private var posting: Task<Void, Never>?
    @State private var cropping = false
    @State private var cutting: Task<Void, Never>?
    @State private var songs = SongLinks.all()
    @State private var music = AppleMusic.access
    @State private var now: NowSong?
    @State private var lookingUp = false
    @State private var recorder = VoiceRecorder()
    @State private var player = FocusPlayer()
    @State private var nearby = Place.Nearby()
    @State private var typed = ""
    @State private var around: [Spot] = []
    @State private var found: [Spot] = []
    @State private var posted = false
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize
    @FocusState private var field: Field?
    @ScaledMetric private var measure = 580  // about 70 characters of Moment type, as in focus
    @ScaledMetric(relativeTo: .subheadline) private var chipWidth: CGFloat = 220
    @ScaledMetric private var fade: CGFloat = 8  // the writing's fade under the title, as high as the text is large
    @State private var head: CGFloat = 0
    @State private var content: CGFloat = 0
    @State private var foot: CGFloat = 0
    @State private var under: CGFloat = 0  // the song's line, held above the footer
    @State private var inset: CGFloat = 0
    private enum Field { case title, text, line, place, spot }

    init(kind: MomentKind, me: Person, people: [Person], onPost: @escaping (Moment) -> Void, onClose: @escaping () -> Void) {
        (self.kind, self.me, self.people, self.onPost, self.onClose) = (kind, me, people, onPost, onClose)
        _draft = State(initialValue: Draft(kind: kind))
    }

    /// A voice recording is under way or taken: the audio sheet is the voice composer then.
    private var voicing: Bool { recorder.phase != .idle || recorder.take != nil }

    /// A sheet is sized to its content up to its 90% max; a spot's list changes as you type, so that sheet keeps its height.
    private var detent: PresentationDetent {
        kind == .spot ? .fraction(0.9) : .height(min(max(head + content + under + foot + inset, 320), UIScreen.main.bounds.height * 0.9))
    }

    var body: some View {
        VStack(spacing: 0) {
            header.onGeometryChange(for: CGFloat.self, of: { $0.size.height }, action: { head = $0 })
            switch kind {
            case .text: textBody
            case .photo: ScrollView { photoBody.onGeometryChange(for: CGFloat.self, of: { $0.size.height }, action: { content = $0 }) }.scrollBounceBehavior(.basedOnSize)
            case .spot: ScrollView { spotBody }.scrollBounceBehavior(.basedOnSize).scrollDismissesKeyboard(.interactively)
            case .audio: ScrollView { audioBody.onGeometryChange(for: CGFloat.self, of: { $0.size.height }, action: { content = $0 }) }.scrollBounceBehavior(.basedOnSize)
            }
            // Outside the list, so choosing a song never leaves it below the fold.
            if kind == .audio, !voicing, draft.song != nil {
                lineField.padding(.horizontal, 20).padding(.top, 12)
                    .onGeometryChange(for: CGFloat.self, of: { $0.size.height }, action: { under = $0 })
            }
            footer.onGeometryChange(for: CGFloat.self, of: { $0.size.height }, action: { foot = max(foot, $0) })
        }
        .onGeometryChange(for: CGFloat.self, of: { $0.safeAreaInsets.bottom }, action: { if inset == 0 { inset = $0 } })  // the home indicator, not the keyboard
        .background(DismissGuard(armed: kind != .text && !untouched && !asking && !cropping) { close() })
        .interactiveDismissDisabled(!untouched)
        .accessibilityAction(.escape) { close() }
        .presentationDetents([detent])
        .presentationCornerRadius(12)
        .presentationDragIndicator(.visible)
        .presentationBackground(kind == .text ? .surface2 : .surface1)
        .task {
            #if DEBUG
            // `-demoPhoto YES`: the photo composer opens with a bundled photo chosen, for UI tests (the system picker cannot be driven).
            // `-demoText "..."` and `-demoSong cover-dreams` fill the other two the same way, for stills.
            let defaults = UserDefaults.standard
            if kind == .photo, let demo = defaults.string(forKey: "demoPhoto") {
                draft.photo = UIImage(named: "photo-pier")
                // `-demoPhoto portrait` cuts it upright: every bundled photo is landscape.
                if demo == "portrait", let cut = draft.photo?.cgImage?.cropping(to: CGRect(x: 400, y: 0, width: 600, height: 933)) { draft.photo = UIImage(cgImage: cut) }
            }
            if kind == .text, let t = defaults.string(forKey: "demoText") { draft.text = t }
            if kind == .audio, let c = defaults.string(forKey: "demoSong") { draft.song = songs.first { $0.cover == c } }
            // `-demoPick broken`: a pick that cannot be loaded.
            if kind == .photo, defaults.string(forKey: "demoPick") != nil { picked = PhotosPickerItem(itemIdentifier: "broken") }
            #endif
            if kind == .text { try? await Task.sleep(for: .milliseconds(500)); field = .text }
        }
        .task {
            // One question for the phone's position per opening: a spot asks for what is around, the others for the place's words.
            if kind == .spot { around = await nearby.around() } else if let here = await Place.here(), field != .place { draft.locate(here) }
        }
        .task(id: draft.query) {
            found = []
            let words = draft.query.trimmed
            guard words.count > 1 else { return }
            try? await Task.sleep(for: .milliseconds(300))
            guard !Task.isCancelled else { return }
            let results = await nearby.search(words)
            if !Task.isCancelled { found = results }
        }
        .onChange(of: recorder.take) { draft.take = $1 }
        .onChange(of: scenePhase) {
            if scenePhase != .active {
                player.pause()
                // The permission alert makes the app inactive in the middle of a start; only leaving it drops one.
                let left = scenePhase == .background
                Task { if left, recorder.phase == .starting { await recorder.reset() } else { await recorder.stop() } }
            } else if kind == .audio, music == .allowed, draft.song?.cover != AppleMusic.cover {
                Task { now = await AppleMusic.current() }  // another song may be playing by now
            }
        }
        .onDisappear { player.pause(); posting?.cancel(); if !posted { Task { await recorder.reset() } } }  // a posted take's file belongs to the moment now
        .sensoryFeedback(.impact(weight: .light), trigger: recorder.phase) { _, new in new == .recording || new == .finishing }
        // A later pick cancels the one still loading.
        .task(id: picked) {
            guard let item = picked else { return }
            pickFailed = false
            let data = try? await item.loadTransferable(type: Data.self)
            var image: UIImage?
            if let data { image = await UIImage.picked(data) }
            guard !Task.isCancelled else { return }
            if let image { (draft.photo, draft.original) = (image, data) } else { pickFailed = true; AccessibilityNotification.Announcement("That photo did not load.").post() }
            picked = nil
        }
    }

    /// Nothing entered, and no recording under way: closing needs no question.
    private var untouched: Bool { draft.isEmpty && (recorder.phase == .idle || recorder.phase == .starting) }

    private func close() {
        posting?.cancel(); posting = nil
        if untouched { onClose() } else { field = nil; asking = true }
    }

    /// An Apple Music song still being looked up is waited for, briefly, so it is posted with its preview and link.
    private func post() {
        guard let lookUp, draft.song?.cover == AppleMusic.cover, draft.song?.previewUrl == nil else { return send() }
        posting = Task {
            await settle(lookUp, within: .seconds(2))
            if !Task.isCancelled { send() }
        }
    }

    private func send() {
        if let m = draft.moment(id: Int(Date.now.timeIntervalSince1970), by: me, at: .now) { posted = true; player.pause(); onPost(m) }
    }

    // MARK: Chrome

    private var header: some View {
        SheetHeader(title: kind == .text ? nil : kind.name, titleID: "composer.kind", closeID: "composer.close", close: close)
            .padding(.top, kind == .text ? 0 : 16)
    }

    private var footer: some View {
        // At accessibility sizes each thing in a row takes its own line, so none is squeezed.
        let stacked = typeSize.isAccessibilitySize
        return Group {
            if asking {
                Question(yes: "Discard", yesID: "composer.discard", onYes: { player.pause(); onClose() },
                         no: kind == .audio && draft.song == nil ? "Keep it" : "Keep writing", noID: "composer.keep", onNo: { asking = false; if kind == .text { field = .text } }) {
                    Text("Discard this moment?").font(.marker).foregroundStyle(.text2)
                }
            } else {
                let row = stacked ? AnyLayout(VStackLayout(alignment: .trailing, spacing: 12)) : AnyLayout(HStackLayout(spacing: 12))
                row {
                    if kind == .spot {
                        if !stacked { Spacer(minLength: 0) }  // a spot is its own place
                    } else {
                        placeChip.dynamicTypeSize(...DynamicTypeSize.accessibility1)  // larger, a long name fills the sheet
                            .frame(maxWidth: .infinity, alignment: stacked ? .trailing : .leading)
                    }
                    Button(action: post) {
                        Text("Post").font(.label).foregroundStyle(ready ? Color.text1 : .text3)
                            .dynamicTypeSize(...DynamicTypeSize.accessibility2)  // the foot must leave the writing room
                    }
                        .buttonStyle(PrimaryStyle(glyph: "arrow.up", labelFirst: true)).disabled(!ready)
                        .accessibilityIdentifier("composer.post")
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .trailing)
        .padding(.horizontal, 20).padding(.top, 12).padding(.bottom, 12)
        .fixedSize(horizontal: false, vertical: true)  // never squeezed by the body, or the sheet never learns its height
    }

    /// Something to post, and neither a photo nor a post already under way.
    private var ready: Bool { draft.canPost && picked == nil && posting == nil }

    /// A wrapping field takes Return as a new line; a place has none. Caught here, before the length limit can cut it off unseen.
    private var placeText: Binding<String> {
        Binding { draft.place } set: {
            let edit = placeEdit($0, from: draft.place)
            if edit.done { field = nil }
            draft.place = edit.place
        }
    }

    /// The composer's place chip (DESIGN.md Chips): filled in with where the person is, theirs to change or clear. Pomegranate Tint once it holds a place.
    private var placeChip: some View {
        let set = !draft.place.isEmpty
        let stacked = typeSize.isAccessibilitySize
        let shape = RoundedRectangle(cornerRadius: 18, style: .circular)  // a capsule at 36pt, still tidy around two or three lines
        return HStack(spacing: 6) {
            Image(systemName: "mappin").font(.system(size: 14)).foregroundStyle(set ? Color.ink : .text2)
            TextField("", text: placeText, prompt: Text("Add a place").foregroundStyle(.text3), axis: stacked ? .vertical : .horizontal)
                .font(.label).foregroundStyle(set ? Color.ink : .text1)
                .focused($field, equals: .place).submitLabel(.done)
                .accessibilityLabel("Place").accessibilityIdentifier("composer.place")
            if set {
                clearButton(.ink) { draft.place = "" }.padding(.trailing, -14).padding(.leading, -10)
                    .accessibilityLabel("Remove place").accessibilityIdentifier("composer.place.clear")
            }
        }
        .padding(.horizontal, 14).frame(minHeight: 36).frame(maxWidth: stacked ? .infinity : chipWidth)
        .fixedSize(horizontal: false, vertical: true)
        .background(set ? Color.pomegranateTint : .surface1, in: shape)
        .overlay { shape.strokeBorder(Color.surface4, lineWidth: 1) }
        .animation(.easeInOut(duration: 0.2), value: set)
        .contentShape(shape).onTapGesture { field = .place }
        .frame(minHeight: 44)
    }

    private func clearButton(_ colour: Color, clear: @escaping () -> Void) -> some View {
        Button(action: clear) {
            Image(systemName: "xmark").font(.system(size: 12, weight: .semibold)).foregroundStyle(colour)
                .frame(width: 44, height: 44).contentShape(.rect)
        }
        .buttonStyle(PressStyle())
    }

    // MARK: Types

    private var textBody: some View {
        VStack(alignment: .leading, spacing: 8) {
            TextField("", text: $draft.title, prompt: Text("Title (optional)").foregroundStyle(.text3))
                .font(.momentTitle).foregroundStyle(.text1).focused($field, equals: .title).submitLabel(.next)
                .dynamicTypeSize(...DynamicTypeSize.accessibility1)  // larger, the small phone shows under three lines of writing
                .onSubmit { field = .text }
                .accessibilityLabel("Title").accessibilityIdentifier("composer.titleField")
            TextEditor(text: $draft.text)
                .font(.moment).foregroundStyle(.text1).scrollContentBackground(.hidden).focused($field, equals: .text)
                .contentMargins(.top, fade - 8, for: .scrollContent)
                .mask {  // scrolled lines fade out under the title instead of being cut there; the editor's 8pt inset and the margin are as high, so text at rest is below it
                    VStack(spacing: 0) {
                        LinearGradient(stops: [.init(color: .clear, location: 0.3), .init(color: .black, location: 1)], startPoint: .top, endPoint: .bottom)
                            .frame(height: fade)
                        Color.black
                    }
                }
                .padding(.horizontal, -5).padding(.top, -8)  // the editor's own inset, so its text lines up with the title
                .overlay(alignment: .topLeading) {
                    if draft.text.isEmpty { Text("Write something").font(.moment).foregroundStyle(.text3).padding(.top, fade - 8).allowsHitTesting(false).accessibilityHidden(true) }
                }
                .accessibilityLabel("Text").accessibilityIdentifier("composer.text")
                .scrollDismissesKeyboard(.interactively)  // dragging the text down lowers the keyboard, as in Notes
        }
        .padding(.horizontal, 20).padding(.top, 8)
        .frame(maxWidth: measure, maxHeight: .infinity, alignment: .top)
        .frame(maxWidth: .infinity)
    }

    private var photoBody: some View {
        VStack(alignment: .leading, spacing: 16) {
            PhotosPicker(selection: $picked, matching: .images) {
                // The feed's frame; a cropped photo is shown whole, in its own shape.
                Color.surface3
                    .aspectRatio(draft.cropped.map { $0.size.width / $0.size.height } ?? 310.0 / 206.0, contentMode: .fit)
                    .overlay {
                        if let photo = draft.cropped ?? draft.photo {
                            Image(uiImage: photo).resizable().scaledToFill()
                        } else {
                            VStack(spacing: 8) {
                                Image(systemName: "photo").font(.system(size: 28)).foregroundStyle(.text2)
                                Text("Choose a photo").font(.label).foregroundStyle(.text2)
                            }
                        }
                    }
                    .clipShape(.rect(cornerRadius: 8))
                    .overlay { RoundedRectangle(cornerRadius: 8).strokeBorder(Color.photoEdge, lineWidth: 0.5) }
                    .contentShape(.rect)
            }
            .buttonStyle(PressStyle())
            .accessibilityLabel(draft.photo == nil ? "Choose a photo" : "Change photo").accessibilityIdentifier("composer.photo.pick")
            .overlay {  // outside the picker, whose label is not on the main actor
                if picked != nil {
                    ProgressView().frame(width: 44, height: 44).background(.surface1, in: .circle)
                        .allowsHitTesting(false).accessibilityLabel("Loading photo")
                }
            }
            .overlay(alignment: .bottomTrailing) { if draft.photo != nil { cropButton } }
            .frame(maxHeight: draft.cropped == nil ? nil : 320)
            .frame(maxWidth: .infinity)
            if pickFailed {
                Text("That photo did not load.").font(.marker).foregroundStyle(.text2).accessibilityIdentifier("composer.photo.failed")
            }
            lineField
        }
        .padding(.horizontal, 20).padding(.top, 8).padding(.bottom, 8)
    }

    private var cropButton: some View {
        Button { field = nil; cropping = true } label: {
            Image(systemName: "crop").font(.system(size: 16, weight: .semibold)).foregroundStyle(.text1)
                .frame(width: 36, height: 36).background(.surface1, in: .circle)
                .frame(width: 48, height: 48).contentShape(.circle)  // a part-height sheet is drawn a little small: 48 stays over 44
        }
        .buttonStyle(PressStyle()).padding(2).disabled(picked != nil)
        .accessibilityLabel("Crop photo").accessibilityIdentifier("composer.photo.crop")
        .fullScreenCover(isPresented: $cropping) {
            if let photo = draft.photo {
                Cropper(photo: photo, crop: draft.crop ?? Crop(), onDone: { new in
                    guard cutting == nil else { return }
                    cutting = Task {
                        let image = await photo.cut(new, from: draft.original)
                        guard !Task.isCancelled else { return }
                        draft.apply(new, cut: image)
                        (cropping, cutting) = (false, nil)
                    }
                }, onCancel: { cutting?.cancel(); (cropping, cutting) = (false, nil) })
                .overlay {
                    if cutting != nil {
                        ProgressView().frame(width: 44, height: 44).background(.surface1, in: .circle)
                            .allowsHitTesting(false).accessibilityLabel("Cropping photo")
                    }
                }
            }
        }
    }

    private var spotBody: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass").foregroundStyle(.text2).accessibilityHidden(true)
                TextField("", text: $typed, prompt: Text("Search or type a place").foregroundStyle(.text3))
                    .font(.moment).foregroundStyle(.text1).focused($field, equals: .spot).submitLabel(.done).autocorrectionDisabled()
                    .onSubmit { if draft.spot == nil, !draft.query.trimmed.isEmpty { draft.spot = Place.rows(typed: draft.query, around: around, found: found).first } }
                    .accessibilityLabel("Search or type a place").accessibilityIdentifier("spot.search")
                    // The field has its own words: cut in the draft alone, it would go on showing what is not shared.
                    .onChange(of: typed) { typed = String($1.prefix(Limit.spot)); draft.query = typed }
                if !typed.isEmpty {
                    clearButton(.text2) { typed = "" }.padding(.trailing, -14)
                        .accessibilityLabel("Clear text").accessibilityIdentifier("spot.search.clear")
                }
            }
            .padding(.horizontal, 16).frame(minHeight: 44).background(.surface3, in: .capsule)
            .contentShape(.capsule).onTapGesture { field = .spot }
            .padding(.horizontal, 8)
            let rows = Place.rows(typed: draft.query, around: around, found: found)
            if let chosen = draft.spot {
                // The others step aside, so who is with you and the line are in sight; a tap brings them back.
                spotRow(chosen).padding(.top, 8)
                withRow
                lineField.padding(.horizontal, 8).padding(.top, 8)
            } else if rows.isEmpty {
                Text("Type where you are.").font(.marker).foregroundStyle(.text2).padding(.horizontal, 8).padding(.vertical, 12)
            } else {
                if draft.query.trimmed.isEmpty { Text("Around you").font(.nahCaption).foregroundStyle(.text2).padding(.horizontal, 8).padding(.top, 8).accessibilityAddTraits(.isHeader) }
                ForEach(rows, id: \.self) { spotRow($0) }
            }
        }
        .padding(.horizontal, 12).padding(.top, 4).padding(.bottom, 8)
    }

    private func spotRow(_ spot: Spot) -> some View {
        let on = draft.spot == spot
        return Button { field = nil; draft.spot = on ? nil : spot } label: {
            HStack(spacing: 12) {
                Image(systemName: "mappin").font(.system(size: 18)).foregroundStyle(on ? Color.ink : .text1)
                    .frame(width: 40, height: 40).background(on ? Color.onPomegranate : .surface3, in: .circle)  // the tint is light in both modes
                VStack(alignment: .leading, spacing: 2) {
                    Text(spot.name).font(.name).foregroundStyle(on ? Color.ink : .text1)
                    if let area = spot.area { Text(area).font(.label).foregroundStyle(on ? Color.ink : .text2) }
                }
                .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
                if on { Image(systemName: "checkmark").font(.system(size: 16, weight: .semibold)).foregroundStyle(Color.ink) }
            }
            .padding(8).frame(minHeight: 64)
            .background(on ? Color.pomegranateTint : .clear, in: .rect(cornerRadius: 12))
            .contentShape(.rect(cornerRadius: 12))
        }
        .buttonStyle(PressStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel([spot.name, spot.area].compactMap { $0 }.joined(separator: ", "))
        .accessibilityAddTraits(on ? [.isButton, .isSelected] : .isButton)
        .accessibilityIdentifier("spot.row.\(spot.name)")
    }

    /// Your circle in one row that scrolls sideways: a tap puts someone with you, another takes them off.
    private var withRow: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("With").font(.nahCaption).foregroundStyle(.text2).padding(.horizontal, 8).accessibilityAddTraits(.isHeader)
            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(alignment: .top, spacing: 4) {
                    ForEach(people) { person in
                        let on = draft.with.contains(person)
                        Button { draft.toggle(person) } label: {
                            VStack(spacing: 4) {
                                Avatar(person: person, size: 48, scales: false)
                                    .padding(4)
                                    .overlay { if on { SwiftUI.Circle().strokeBorder(Color.pomegranate, lineWidth: 2) } }
                                    .overlay(alignment: .bottomTrailing) {
                                        if on {
                                            Image(systemName: "checkmark.circle.fill").font(.system(size: 18))
                                                .symbolRenderingMode(.palette).foregroundStyle(Color.onPomegranate, .pomegranate)
                                        }
                                    }
                                Text(person.name).font(.nahCaption).foregroundStyle(.text1).lineLimit(1)
                                    .dynamicTypeSize(...DynamicTypeSize.accessibility1)
                            }
                            .frame(minWidth: 64).frame(maxWidth: 120).contentShape(.rect)
                        }
                        .buttonStyle(PressStyle())
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(person.name)
                        .accessibilityAddTraits(on ? [.isButton, .isSelected] : .isButton)
                        .accessibilityIdentifier("spot.with.\(person.name)")
                    }
                }
                .padding(.horizontal, 8)
            }
            .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.top, 8)
    }

    /// Record on top, songs under it. Recording puts the songs aside and this is the voice composer; a chosen song puts the record row aside.
    @ViewBuilder private var audioBody: some View {
        if voicing {
            voiceBody
        } else {
            VStack(spacing: 0) {
                if draft.song == nil {
                    recordRow
                    Rectangle().fill(.surface4).frame(height: 1).padding(.horizontal, 12).padding(.top, 8).padding(.bottom, 8)
                }
                musicBody
            }
        }
    }

    private var recordRow: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 16) {
                Button { player.pause(); Task { await recorder.start() } } label: {
                    Image(systemName: "mic.fill").font(.system(size: 28)).foregroundStyle(Color.onPomegranate)
                }
                .buttonStyle(RecordStyle(size: 72))
                .accessibilityLabel("Record").accessibilityHint("Record your voice, up to a minute").accessibilityIdentifier("voice.record")
                VStack(alignment: .leading, spacing: 2) {
                    Text("Record your voice").font(.name).foregroundStyle(.text1)
                    Text("Up to a minute").font(.label).foregroundStyle(.text2)
                }
                Spacer(minLength: 0)
            }
            if let trouble = recorder.trouble {
                VStack(alignment: .leading, spacing: 4) {
                    Text(trouble == .denied ? "Nah? can't use the microphone." : "Recording did not start.").font(.marker).foregroundStyle(.text2)
                    if trouble == .denied, let settings = URL(string: UIApplication.openSettingsURLString) {
                        Link("Open Settings", destination: settings).font(.label).foregroundStyle(.text1).frame(minHeight: 44)
                    }
                }
                .accessibilityIdentifier("voice.trouble")
            }
        }
        .padding(.horizontal, 20).padding(.top, 8)
    }

    private var musicBody: some View {
        VStack(alignment: .leading, spacing: 4) {
            if songs.isEmpty {
                Text("No songs to pick from here yet.").font(.marker).foregroundStyle(.text2).padding(.vertical, 12)
            }
            if let now {
                Text(now.label).font(.nahCaption).foregroundStyle(.text2).padding(.horizontal, 8).accessibilityHidden(true)  // the row says it
                songRow(now.song, saying: now.label).padding(.bottom, 12)
            } else if music == .ask {
                askRow
            }
            ForEach(songs) { songRow($0) }
        }
        .padding(.horizontal, 12).padding(.top, 4).padding(.bottom, 8)
        // A player per chosen song: choosing another cancels this task, which stops the one before. It never starts by itself.
        .task { if music == .allowed { now = await AppleMusic.current() } }
        .task(id: draft.song.map { "\($0.cover) \($0.previewUrl?.absoluteString ?? "")" }) {
            player = FocusPlayer()
            guard let url = draft.song?.previewUrl else { return }
            await player.run(url: url, fallback: 30, autoplay: false)
        }
    }

    private func songRow(_ song: SongLinks, saying: String? = nil) -> some View {
        let on = draft.song?.cover == song.cover
        return Button { choose(song) } label: {
            HStack(spacing: 12) {
                SongCover(art: song.cover, picture: song.art).frame(width: 48, height: 48).clipShape(.rect(cornerRadius: 6))
                    .overlay { RoundedRectangle(cornerRadius: 6).strokeBorder(Color.photoEdge, lineWidth: 0.5) }
                VStack(alignment: .leading, spacing: 2) {
                    Text(song.title).font(.name).foregroundStyle(on ? Color.ink : .text1)
                    Text(song.artist).font(.label).foregroundStyle(on ? Color.ink : .text2)
                }
                .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
                if on { Image(systemName: "checkmark").font(.system(size: 16, weight: .semibold)).foregroundStyle(Color.ink) }
            }
            .padding(8).frame(minHeight: 64)
            .background(on ? Color.pomegranateTint : .clear, in: .rect(cornerRadius: 12))
            .contentShape(.rect(cornerRadius: 12))
        }
        .buttonStyle(PressStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel([saying, song.title, song.artist].compactMap { $0 }.joined(separator: ", "))
        .accessibilityAddTraits(on ? [.isButton, .isSelected] : .isButton)
        .accessibilityIdentifier("composer.song.\(song.cover)")
        // Hearing the chosen song is its own button on the cover; the row still only chooses.
        .overlay(alignment: .leading) {
            if on, lookingUp && song.cover == AppleMusic.cover || song.previewUrl != nil && !player.failed {
                previewButton(song).padding(.leading, 8)
            }
        }
    }

    /// Permission is asked here, in context, and only on this tap (HIG privacy).
    private var askRow: some View {
        Button {
            Task {
                music = await AppleMusic.request() ? .allowed : .refused
                if music == .allowed { now = await AppleMusic.current() }
            }
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "music.note").font(.system(size: 18)).frame(width: 48)
                Text("Use what's playing in Apple Music").font(.label).multilineTextAlignment(.leading)
                Spacer(minLength: 0)
            }
            .foregroundStyle(.text2).padding(8).frame(minHeight: 48).contentShape(.rect)
        }
        .buttonStyle(PressStyle()).accessibilityIdentifier("composer.music.ask")
    }

    /// Apple Music's song is looked up only once it is chosen, so nothing about it leaves the phone before that.
    /// A tap on the chosen song lets it go, and the record row is back.
    private func choose(_ song: SongLinks) {
        if draft.song?.cover == song.cover { draft.song = nil; return }
        draft.song = song
        guard song.cover == AppleMusic.cover, song.previewUrl == nil, let id = now?.storeID else { return }
        lookingUp = true
        lookUp = Task {
            defer { lookingUp = false }
            guard let found = await AppleMusic.lookUp(id, for: song) else { return }
            if now?.storeID == id { now?.song = found }
            draft.found(found, for: song)
        }
    }

    /// The disc on the chosen cover, and while it plays the progress along the cover's lower edge (DESIGN.md Bottom Sheet).
    private func previewButton(_ song: SongLinks) -> some View {
        Button(action: player.toggle) {
            ZStack {
                SwiftUI.Circle().fill(.surface1).frame(width: 28, height: 28)
                if player.ready {
                    Image(systemName: player.playing ? "pause.fill" : "play.fill").font(.system(size: 12)).foregroundStyle(.text1)
                } else {
                    ProgressView().controlSize(.mini)
                }
            }
            .frame(width: 48, height: 48)
            .overlay(alignment: .bottomLeading) {
                if player.playing { Rectangle().fill(.pomegranate).frame(width: 48 * player.played(whole: reduceMotion), height: 3) }
            }
            .clipShape(.rect(cornerRadius: 6))
            .contentShape(.rect)
        }
        .buttonStyle(PressStyle()).disabled(!player.ready)
        .accessibilityLabel(player.playing ? "Pause preview" : player.ready ? "Play preview of \(song.title)" : "Loading preview of \(song.title)")
        .accessibilityIdentifier("composer.preview")
    }

    private var voiceBody: some View {
        VStack(alignment: .leading, spacing: 16) {
            if let take = recorder.take {
                HStack(spacing: 12) {
                    Button(action: player.toggle) {
                        Image(systemName: player.playing ? "pause.fill" : "play.fill").font(.system(size: 14)).foregroundStyle(.text1)
                            .frame(width: 40, height: 40).background(.surface3, in: .circle)
                            .padding(2).contentShape(.circle)  // 44pt tap area
                    }
                    .buttonStyle(PressStyle()).padding(-2)
                    .accessibilityLabel(player.playing ? "Pause" : "Play").accessibilityIdentifier("voice.play")
                    LiveWaveform(levels: recorder.levels, played: player.played(whole: reduceMotion), playing: player.playing).accessibilityHidden(true)
                    HStack(spacing: 0) {
                        Text(clipTime(Int(player.elapsed))).foregroundStyle(.text1)
                        Text(" / \(clipTime(take.seconds))").foregroundStyle(.text2)
                    }
                    .font(.nahCaption).fixedSize()  // one line at any size; the waveform gives way
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(clipTime(Int(player.elapsed))) of \(clipTime(take.seconds))").accessibilityIdentifier("voice.time")
                }
                if let words = take.transcript {
                    ScrollView { Text(words).font(.moment).foregroundStyle(.text1).frame(maxWidth: .infinity, alignment: .leading).accessibilityIdentifier("voice.transcript") }
                        .frame(maxHeight: 160).scrollBounceBehavior(.basedOnSize)
                }
                Button { Task { await recorder.reset() } } label: {
                    Text("Record again").font(.label).foregroundStyle(.text2).padding(.vertical, 14).contentShape(.rect)
                }
                .buttonStyle(PressStyle()).padding(.vertical, -4).accessibilityIdentifier("voice.again")
                lineField
            } else {
                VStack(spacing: 12) {
                    LiveWaveform(levels: recorder.levels, growing: true, height: 56).frame(width: 300).accessibilityHidden(true)
                    HStack(spacing: 0) {
                        Text(clipTime(Int(recorder.elapsed))).foregroundStyle(.text1)
                        Text(" / \(clipTime(Limit.voice))").foregroundStyle(.text2)
                    }
                    .font(.nahCaption).accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(clipTime(Int(recorder.elapsed))) of \(clipTime(Limit.voice))").accessibilityIdentifier("voice.time")
                    Button { Task { if recorder.phase == .recording { await recorder.stop() } else { await recorder.start() } } } label: {
                        if recorder.phase == .starting {
                            ProgressView()
                        } else {
                            Image(systemName: recorder.phase == .recording ? "stop.fill" : "mic.fill").font(.system(size: 26)).foregroundStyle(Color.onPomegranate)
                        }
                    }
                    .buttonStyle(RecordStyle()).disabled(recorder.phase == .starting || recorder.phase == .finishing)
                    .accessibilityLabel(recorder.phase == .starting ? "Starting" : recorder.phase == .recording ? "Stop" : "Record").accessibilityIdentifier("voice.record")
                }
                .frame(maxWidth: .infinity)
                if recorder.transcribes, recorder.phase != .idle, recorder.phase != .starting {
                    ScrollView { (Text(recorder.heard.final).foregroundStyle(.text1) + Text(recorder.heard.tail).foregroundStyle(.text2)).font(.moment)
                        .frame(maxWidth: .infinity, alignment: .leading).accessibilityIdentifier("voice.transcript") }
                        .defaultScrollAnchor(.bottom).frame(height: 112).scrollBounceBehavior(.basedOnSize)
                }
            }
        }
        .padding(.horizontal, 20).padding(.top, 8).padding(.bottom, 8)
        .task(id: recorder.take) {
            guard let take = recorder.take else { return }
            await player.run(url: take.url, fallback: Double(take.seconds), autoplay: false)
        }
    }

    private var lineField: some View {
        TextField("", text: $draft.line, prompt: Text("Add a line (optional)").foregroundStyle(.text3), axis: .vertical)
            .font(.bodyLine).foregroundStyle(.text1).lineLimit(1...3).focused($field, equals: .line)
            .accessibilityLabel("Line").accessibilityIdentifier("composer.line")
    }
}

/// The head of a sheet: the close mark at the leading edge and, where the sheet has a name, its name in the middle.
struct SheetHeader: View {
    let title: String?
    let titleID: String
    let closeID: String
    let close: () -> Void

    var body: some View {
        ZStack {
            if let title { Text(title).font(.label).foregroundStyle(.text2).accessibilityAddTraits(.isHeader).accessibilityIdentifier(titleID) }
            HStack {
                Button(action: close) {
                    Image(systemName: "xmark").font(.system(size: 16, weight: .semibold)).foregroundStyle(.text1)
                        .frame(width: 44, height: 44).contentShape(.circle)
                }
                .buttonStyle(PressStyle())
                .accessibilityLabel("Close").accessibilityIdentifier(closeID)
                Spacer()
            }
        }
        .padding(.horizontal, 12).padding(.bottom, 4)
    }
}

/// A question asked once before something is undone: the words, then the destructive button and the way out; at accessibility sizes a line each.
struct Question<Words: View>: View {
    let yes: String
    let yesID: String
    let onYes: () -> Void
    let no: String
    let noID: String
    let onNo: () -> Void
    /// Words too long to share a row.
    var lines = false
    @ViewBuilder let words: Words
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let stacked = lines || typeSize.isAccessibilitySize
        let row = stacked ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12)) : AnyLayout(HStackLayout(spacing: 12))
        VStack(alignment: .leading, spacing: 12) {
            words
            row {
                Button(action: onYes) { Text(yes).font(.label).foregroundStyle(.text1) }
                    .buttonStyle(PrimaryStyle(glyph: "xmark", fill: .destructive, pressed: .destructive.opacity(0.85)))
                    .accessibilityIdentifier(yesID)
                if !stacked { Spacer(minLength: 8) }
                Button(action: onNo) { Text(no).font(.label).foregroundStyle(.text1) }
                    .buttonStyle(GhostStyle()).accessibilityIdentifier(noID)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .contain)
    }
}

/// Swiping a sheet down with something entered cannot dismiss it (`interactiveDismissDisabled`), and UIKit does not report the
/// attempt for this sheet, so a pan watcher on the window, running alongside the system's, asks instead. Only a swipe that
/// starts in the top of the sheet (its handle and header) counts, so scrolling the text never asks.
struct DismissGuard: UIViewControllerRepresentable {
    let armed: Bool
    /// How far down from the top a swipe may start.
    var reach: CGFloat = 100
    let attempt: () -> Void

    func makeUIViewController(context: Context) -> Probe { Probe() }
    func updateUIViewController(_ vc: Probe, context: Context) { (vc.armed, vc.reach, vc.attempt) = (armed, reach, attempt)
        DispatchQueue.main.async { vc.hook() }
    }

    final class Probe: UIViewController, UIGestureRecognizerDelegate {
        var armed = false
        var reach: CGFloat = 100
        var attempt: () -> Void = {}
        private var start = CGPoint.zero
        private var armedAtStart = false
        private weak var hooked: UIView?

        override func viewDidAppear(_ animated: Bool) { super.viewDidAppear(animated); hook() }

        func hook() {
            guard let container = view.window, hooked !== container else { return }
            hooked = container
            let pan = UIPanGestureRecognizer(target: self, action: #selector(pan(_:)))
            pan.delegate = self
            pan.cancelsTouchesInView = false
            container.addGestureRecognizer(pan)
        }

        @objc private func pan(_ g: UIPanGestureRecognizer) {
            guard let container = g.view else { return }
            switch g.state {
            case .began:
                // By the end, a swipe that only scrolled a form back up has reached its top.
                armedAtStart = armed
                start = g.location(in: container)
                start.y -= (parent?.view ?? view).convert(CGPoint.zero, to: nil).y  // from the sheet's top edge
            case .ended:
                if armed, armedAtStart, start.y < reach, g.translation(in: container).y > 60 { attempt() }
            default: break
            }
        }

        func gestureRecognizer(_ g: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool { true }
    }
}

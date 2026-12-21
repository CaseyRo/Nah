import PhotosUI
import SwiftUI

/// What a person may write (the moments spec). Nothing here is ever shown as a counter.
nonisolated enum Limit {
    static let text = 10_000, title = 100, line = 140
    /// The spec names no limit for a place; a place is a few words.
    static let place = 60
}

extension String {
    fileprivate var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }
    fileprivate var nilIfEmpty: String? { isEmpty ? nil : self }
}

/// A moment being composed. Nothing is kept: closing the sheet drops it.
struct Draft {
    let kind: MomentKind
    // Over the limit the text stops growing: whatever would go past it is cut off.
    var title = "" { didSet { if title.count > Limit.title { title = String(title.prefix(Limit.title)) } } }
    var text = "" { didSet { if text.count > Limit.text { text = String(text.prefix(Limit.text)) } } }
    var line = "" { didSet { if line.count > Limit.line { line = String(line.prefix(Limit.line)) } } }
    var place = "" { didSet { if place.count > Limit.place { place = String(place.prefix(Limit.place)) } } }
    var photo: UIImage?
    var song: SongLinks?

    /// Post is on only when there is something to post.
    var canPost: Bool {
        switch kind {
        case .text: !text.trimmed.isEmpty
        case .photo: photo != nil
        case .music: song != nil
        case .voice: false
        }
    }

    /// Nothing entered: closing needs no question.
    var isEmpty: Bool { [title, text, line, place].allSatisfy(\.isEmpty) && photo == nil && song == nil }

    func moment(id: Int, by: Person, at: Date) -> Moment? {
        guard canPost else { return nil }
        let place = place.trimmed.nilIfEmpty, line = line.trimmed.nilIfEmpty
        switch kind {
        case .text: return Moment(id: id, by: by, at: at, body: .text(title: title.trimmed.nilIfEmpty, text.trimmed), place: place)
        case .photo: return Moment(id: id, by: by, at: at, body: .photo(image: "posted", line: line), place: place, picture: photo)
        case .music: return song.map { Moment(id: id, by: by, at: at, body: .music(title: $0.title, artist: $0.artist, art: $0.cover), place: place, line: line) }
        case .voice: return nil
        }
    }
}

/// The sheet a + choice opens. Mocked: posting hands the moment back to the feed and sends nothing.
struct Composer: View {
    let kind: MomentKind
    let me: Person
    let onPost: (Moment) -> Void
    let onClose: () -> Void

    @State private var draft: Draft
    @State private var asking = false
    @State private var picked: PhotosPickerItem?
    @State private var songs = SongLinks.all()
    @FocusState private var field: Field?
    @State private var head: CGFloat = 0
    @State private var content: CGFloat = 0
    @State private var foot: CGFloat = 0
    @State private var inset: CGFloat = 0
    private enum Field { case title, text, line, place }

    init(kind: MomentKind, me: Person, onPost: @escaping (Moment) -> Void, onClose: @escaping () -> Void) {
        (self.kind, self.me, self.onPost, self.onClose) = (kind, me, onPost, onClose)
        _draft = State(initialValue: Draft(kind: kind))
    }

    /// Sized to its content up to the sheet's 90% max; the text composer takes the whole 90%.
    private var detent: PresentationDetent {
        kind == .text ? .fraction(0.9) : .height(min(max(head + content + foot + inset, 320), UIScreen.main.bounds.height * 0.9))
    }

    var body: some View {
        VStack(spacing: 0) {
            header.onGeometryChange(for: CGFloat.self, of: { $0.size.height }, action: { head = $0 })
            switch kind {
            case .text: textBody
            case .photo: ScrollView { photoBody.onGeometryChange(for: CGFloat.self, of: { $0.size.height }, action: { content = $0 }) }.scrollBounceBehavior(.basedOnSize)
            case .music: ScrollView { musicBody.onGeometryChange(for: CGFloat.self, of: { $0.size.height }, action: { content = $0 }) }.scrollBounceBehavior(.basedOnSize)
            case .voice: EmptyView()
            }
            footer.onGeometryChange(for: CGFloat.self, of: { $0.size.height }, action: { foot = max(foot, $0) })
        }
        .onGeometryChange(for: CGFloat.self, of: { $0.safeAreaInsets.bottom }, action: { if inset == 0 { inset = $0 } })  // the home indicator, not the keyboard
        .background(DismissGuard { asking = true })
        .interactiveDismissDisabled(!draft.isEmpty)
        .accessibilityAction(.escape) { close() }
        .presentationDetents([detent])
        .presentationCornerRadius(12)
        .presentationDragIndicator(.visible)
        .presentationBackground(.surface1)
        .task {
            #if DEBUG
            // `-demoPhoto YES`: the photo composer opens with a bundled photo chosen, for UI tests (the system picker cannot be driven).
            // `-demoText "..."` and `-demoSong cover-dreams` fill the other two the same way, for stills.
            let defaults = UserDefaults.standard
            if kind == .photo, defaults.bool(forKey: "demoPhoto") { draft.photo = UIImage(named: "photo-pier") }
            if kind == .text, let t = defaults.string(forKey: "demoText") { draft.text = t }
            if kind == .music, let c = defaults.string(forKey: "demoSong") { draft.song = songs.first { $0.cover == c } }
            #endif
            if kind == .text { try? await Task.sleep(for: .milliseconds(500)); field = .text }
        }
        .onChange(of: picked) { _, item in
            Task {
                guard let data = try? await item?.loadTransferable(type: Data.self), let image = UIImage(data: data) else { return }
                draft.photo = await image.byPreparingThumbnail(ofSize: CGSize(width: 1600, height: 1600)) ?? image
            }
        }
    }

    private func close() {
        if draft.isEmpty { onClose() } else { field = nil; asking = true }
    }

    private func post() {
        if let m = draft.moment(id: Int(Date.now.timeIntervalSince1970), by: me, at: .now) { onPost(m) }
    }

    // MARK: Chrome

    private var header: some View {
        ZStack {
            Text(kind.name).font(.label).foregroundStyle(.text2).accessibilityIdentifier("composer.kind")
            HStack {
                Button(action: close) {
                    Image(systemName: "xmark").font(.system(size: 16, weight: .semibold)).foregroundStyle(.text1)
                        .frame(width: 44, height: 44).contentShape(.circle)
                }
                .buttonStyle(PressStyle())
                .accessibilityLabel("Close").accessibilityIdentifier("composer.close")
                Spacer()
            }
        }
        .padding(.horizontal, 12).padding(.top, 16).padding(.bottom, 4)
        // Swiping down from the header with something entered asks to discard, whether or not UIKit reports the attempt (see DismissGuard).
        .contentShape(.rect)
        .simultaneousGesture(DragGesture(minimumDistance: 24).onEnded { if $0.translation.height > 60, !draft.isEmpty, !asking { close() } })
    }

    @ViewBuilder private var footer: some View {
        Group {
            if asking {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Discard this moment?").font(.marker).foregroundStyle(.text2)
                    HStack(spacing: 12) {
                        Button { onClose() } label: { Text("Discard").font(.label).foregroundStyle(.text1) }
                            .buttonStyle(PrimaryStyle(glyph: "xmark", fill: .destructive, pressed: .destructive.opacity(0.85)))
                            .accessibilityIdentifier("composer.discard")
                        Spacer(minLength: 8)
                        Button { asking = false; if kind == .text { field = .text } } label: { Text("Keep writing").font(.label).foregroundStyle(.text1) }
                            .buttonStyle(GhostStyle()).accessibilityIdentifier("composer.keep")
                    }
                }
                .accessibilityElement(children: .contain)
            } else {
                HStack(spacing: 12) {
                    placeChip
                    Spacer(minLength: 0)
                    Button(action: post) { Text("Post").font(.label).foregroundStyle(draft.canPost ? Color.text1 : .text3) }
                        .buttonStyle(PrimaryStyle(glyph: "arrow.up")).disabled(!draft.canPost)
                        .accessibilityIdentifier("composer.post")
                }
            }
        }
        .padding(.horizontal, 20).padding(.top, 12).padding(.bottom, 12)
    }

    /// The composer's place chip (DESIGN.md Chips): typed, never located. Pomegranate Tint once it holds a place.
    private var placeChip: some View {
        let set = !draft.place.isEmpty
        return HStack(spacing: 6) {
            Image(systemName: "mappin").font(.system(size: 14)).foregroundStyle(set ? Color.ink : .text2)
            TextField("", text: $draft.place, prompt: Text("Add a place").foregroundStyle(.text3))
                .font(.label).foregroundStyle(set ? Color.ink : .text1)
                .focused($field, equals: .place).submitLabel(.done)
                .accessibilityLabel("Place").accessibilityIdentifier("composer.place")
        }
        .padding(.horizontal, 14).frame(height: 36).frame(maxWidth: 220)
        .background(set ? Color.pomegranateTint : .surface1, in: .capsule)
        .overlay { Capsule().strokeBorder(Color.surface4, lineWidth: 1) }
        .animation(.easeInOut(duration: 0.2), value: set)
        .contentShape(.capsule).onTapGesture { field = .place }
        .frame(minHeight: 44)
    }

    // MARK: Types

    private var textBody: some View {
        VStack(alignment: .leading, spacing: 8) {
            TextField("", text: $draft.title, prompt: Text("Title (optional)").foregroundStyle(.text3))
                .font(.momentTitle).foregroundStyle(.text1).focused($field, equals: .title).submitLabel(.next)
                .onSubmit { field = .text }
                .accessibilityLabel("Title").accessibilityIdentifier("composer.titleField")
            TextEditor(text: $draft.text)
                .font(.moment).foregroundStyle(.text1).scrollContentBackground(.hidden).focused($field, equals: .text)
                .padding(.horizontal, -5).padding(.top, -8)  // the editor's own inset, so its text lines up with the title
                .overlay(alignment: .topLeading) {
                    if draft.text.isEmpty { Text("Write something").font(.moment).foregroundStyle(.text3).allowsHitTesting(false).accessibilityHidden(true) }
                }
                .accessibilityLabel("Text").accessibilityIdentifier("composer.text")
        }
        .padding(.horizontal, 20).padding(.top, 8)
        .frame(maxHeight: .infinity, alignment: .top)
    }

    private var photoBody: some View {
        VStack(alignment: .leading, spacing: 16) {
            PhotosPicker(selection: $picked, matching: .images) {
                Color.surface3
                    .aspectRatio(310.0 / 206.0, contentMode: .fit)
                    .overlay {
                        if let photo = draft.photo {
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
            lineField
        }
        .padding(.horizontal, 20).padding(.top, 8).padding(.bottom, 8)
    }

    private var musicBody: some View {
        VStack(alignment: .leading, spacing: 4) {
            if songs.isEmpty {
                Text("No songs to pick from here yet.").font(.marker).foregroundStyle(.text2).padding(.vertical, 12)
            }
            ForEach(songs) { song in
                let on = draft.song?.cover == song.cover
                Button { draft.song = song } label: {
                    HStack(spacing: 12) {
                        Image(song.cover).resizable().scaledToFill().frame(width: 48, height: 48).clipShape(.rect(cornerRadius: 6))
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
                .accessibilityLabel("\(song.title), \(song.artist)").accessibilityAddTraits(on ? [.isButton, .isSelected] : .isButton)
                .accessibilityIdentifier("composer.song.\(song.cover)")
            }
            if draft.song != nil { lineField.padding(.top, 12) }
        }
        .padding(.horizontal, 12).padding(.top, 4).padding(.bottom, 8)
    }

    private var lineField: some View {
        TextField("", text: $draft.line, prompt: Text("Add a line (optional)").foregroundStyle(.text3), axis: .vertical)
            .font(.bodyLine).foregroundStyle(.text1).lineLimit(1...3).focused($field, equals: .line)
            .padding(.horizontal, 8)
            .accessibilityLabel("Line").accessibilityIdentifier("composer.line")
    }
}

/// Swiping the sheet down with something entered cannot dismiss it (`interactiveDismissDisabled`); UIKit still reports the attempt,
/// which SwiftUI does not, so the composer can ask. SwiftUI's own delegate stays in place and gets everything else.
private struct DismissGuard: UIViewControllerRepresentable {
    let attempt: () -> Void

    func makeUIViewController(context: Context) -> Probe { Probe(attempt: attempt) }
    func updateUIViewController(_ vc: Probe, context: Context) {
        vc.attempt = attempt
        DispatchQueue.main.async { vc.hook() }  // after SwiftUI has applied this update to the sheet
    }

    final class Probe: UIViewController, UIAdaptivePresentationControllerDelegate {
        var attempt: () -> Void
        nonisolated(unsafe) private weak var original: NSObject?

        init(attempt: @escaping () -> Void) {
            self.attempt = attempt
            super.init(nibName: nil, bundle: nil)
        }
        required init?(coder: NSCoder) { fatalError() }

        override func viewDidAppear(_ animated: Bool) { super.viewDidAppear(animated); hook() }
        override func viewDidLayoutSubviews() { super.viewDidLayoutSubviews(); hook() }  // SwiftUI may set its delegate again

        func hook() {
            // The sheet's own controller is the nearest ancestor (or self) that was presented.
            var v: UIViewController? = self
            while let c = v, c.presentingViewController == nil { v = c.parent }
            try? "hook v=\(String(describing: v)) pc=\(String(describing: v?.presentationController)) modal=\(v?.isModalInPresentation ?? false) \(self.isModalInPresentation) \(String(describing: v?.parent))\n".write(toFile: "/tmp/guard.txt", atomically: true, encoding: .utf8)
            guard let p = v?.presentationController, p.delegate !== self else { return }
            original = p.delegate as? NSObject
            p.delegate = self
        }

        func presentationControllerDidAttemptToDismiss(_ presentationController: UIPresentationController) { try? "attempt".write(toFile: "/tmp/attempt.txt", atomically: true, encoding: .utf8); attempt() }

        nonisolated override func forwardingTarget(for aSelector: Selector!) -> Any? { original?.responds(to: aSelector) == true ? original : nil }
        nonisolated override func responds(to aSelector: Selector!) -> Bool { super.responds(to: aSelector) || original?.responds(to: aSelector) == true }
    }
}

import SwiftUI

/// A moment opened on its own; `reading` opens a voice moment on its transcript with nothing playing.
struct Focus: Identifiable, Hashable {
    let moment: Moment
    var reading = false
    var id: Int { moment.id * 2 + (reading ? 1 : 0) }
    static func == (a: Focus, b: Focus) -> Bool { a.id == b.id }
    func hash(into h: inout Hasher) { h.combine(id) }
}

/// What a row needs to open focus from itself: the zoom's namespace and the way in.
struct FocusLink {
    let space: Namespace.ID
    let open: (Focus) -> Void
}

extension View {
    /// The row element a moment grows from: the element itself, never a container with its caption, clipped to its own corners (the system applies the clip at rest too, and takes one radius only: 0 for a shape that clips itself) with no background of the system's.
    @ViewBuilder func focusSource(_ link: FocusLink?, _ focus: Focus, radius: CGFloat = 8) -> some View {
        if let link { matchedTransitionSource(id: focus, in: link.space) { $0.clipShape(.rect(cornerRadius: radius)).background(.clear) } } else { self }
    }
}

private struct Leave { var run: () -> Void = {}; var byDrag = false }

extension EnvironmentValues {
    /// Reduce Motion, real or the recordings' demo flag.
    @Entry var reducedMotion = false
    @Entry fileprivate var leave = Leave()
    /// Inside focus, and whether the moment there is the viewer's own.
    @Entry var inFocus = false
    @Entry var focusMine = false
    /// Inside a person's page.
    @Entry var onPage = false
}

/// Under Reduce Motion focus is not a system presentation, so a drag down leaves by hand; otherwise the zoom's own drag does it.
private struct DragToLeave: ViewModifier {
    var on: Bool
    @Environment(\.leave) private var leave

    func body(content: Content) -> some View {
        content.simultaneousGesture(DragGesture(minimumDistance: 20).onEnded {
            if on, leave.byDrag, $0.translation.height > 80, $0.translation.height > abs($0.translation.width) { leave.run() }
        })
    }
}

/// A drag down that starts with the scroll at its top leaves, with or without Reduce Motion: the scroll view swallows the zoom's own drag.
struct LeaveFromTop: ViewModifier {
    @Environment(\.leave) private var leave
    @State private var top = true
    @State private var fromTop: Bool?

    func body(content: Content) -> some View {
        content
            .onScrollGeometryChange(for: Bool.self, of: { $0.contentOffset.y + $0.contentInsets.top <= 1 }) { top = $1 }
            .simultaneousGesture(DragGesture(minimumDistance: 20)
                .onChanged { _ in if fromTop == nil { fromTop = top } }
                .onEnded {
                    if fromTop == true, $0.translation.height > 80, $0.translation.height > abs($0.translation.width) { leave.run() }
                    fromTop = nil
                })
    }
}

/// The feed's reaction disc under someone else's moment, or who reacted under your own. Spans its container; the centred layouts add the 24pt margins.
struct FocusReactions: View {
    let moment: Moment
    /// Lying over a photo: who reacted needs its own solid backing (the disc has one).
    var overPhoto = false
    @Environment(\.focusMine) private var mine
    @Environment(\.reducedMotion) private var reduced

    var body: some View {
        // Your own moment with no reactions has no foot: an empty one is a nameless element for VoiceOver.
        if !mine || !moment.reactions.isEmpty { Group { if mine { ReactorList(moment: moment, ground: overPhoto ? .surface1 : .surface2).padding(overPhoto ? 12 : 0).background(overPhoto ? Color.surface1 : .clear, in: .rect(cornerRadius: 22)) } else { ReactionButton(id: moment.id, motion: !reduced) } }
            .frame(maxWidth: .infinity, alignment: .leading) }  // the disc at the leading edge, so the row has the width it has on the feed
    }
}

/// Centred on the ground; the whole column scrolls only when it is taller than the screen.
struct FocusColumn<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        GeometryReader { g in
            ScrollView {
                VStack(spacing: 0) { content }.frame(maxWidth: .infinity, minHeight: g.size.height - 44).padding(.top, 44)  // under the close mark
            }
            .scrollBounceBehavior(.basedOnSize)
            .modifier(LeaveFromTop())
        }
    }
}

/// Media in focus hides the status bar (HIG, status bars); a tap on the media or the bare ground shows it, another hides it.
private struct MediaStatusBar: ViewModifier {
    var on: Bool
    var backing: Color
    @State private var shown = false
    @Environment(Reacting.self) private var reacting

    func body(content: Content) -> some View {
        // Read at render: the tap that folds an open row does nothing else, whichever of the two gestures runs first.
        let folding = reacting.open != nil
        content.contentShape(.rect)
            .onTapGesture { if on, !folding { shown.toggle() } }
            // Keeps the shown bar readable over the media, and fades with it; a zero height strip whose background fills the top safe area.
            .overlay(alignment: .top) {
                Color.clear.frame(height: 0).background(backing, ignoresSafeAreaEdges: .top)
                    .opacity(shown ? 1 : 0).allowsHitTesting(false)
            }
            .statusBarHidden(on && !shown)
            .animation(.easeOut(duration: 0.25), value: shown)
    }
}

extension View { func mediaStatusBar(_ on: Bool = true, backing: Color = .clear) -> some View { modifier(MediaStatusBar(on: on, backing: backing)) } }

/// The close mark; over a picture it sits on a solid Surface 1 disc, so it reads on anything.
private struct CloseMark: View {
    let disc: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "xmark").font(.system(size: 15, weight: .medium)).foregroundStyle(.text2)
                .discTarget(disc)
        }
        .buttonStyle(PressStyle()).padding(.trailing, 10)
        .accessibilityLabel("Close").accessibilityIdentifier("focus.close")
    }
}

extension View {
    /// A glyph's 44pt target, on a solid 32pt disc where a picture lies under it.
    func discTarget(_ disc: Bool) -> some View {
        frame(width: 32, height: 32).background(disc ? Color.surface1 : .clear, in: .circle)
            .frame(width: 44, height: 44).contentShape(.rect)
    }
}

extension View { fileprivate func dragToLeave(_ on: Bool = true) -> some View { modifier(DragToLeave(on: on)) } }

struct FocusView: View {
    let focus: Focus
    /// Set under Reduce Motion, where the feed hosts focus itself; nil inside the system's full-screen cover.
    var onClose: (() -> Void)?
    var isMine = false
    @Environment(\.dismiss) private var dismiss
    @Environment(Reacting.self) private var reacting
    /// Only a landscape photo can turn the interface.
    @State private var landscape = false
    /// Turned back: focus is on its way out once the turn is done.
    @State private var closing = false
    /// The photo is pinched larger and may lie under the close mark.
    @State private var zoomed = false

    var body: some View {
        content
            // Turned, the zoom's own drag would show the feed sideways: a drag down turns back first, by hand.
            .environment(\.leave, Leave(run: leave, byDrag: onClose != nil || landscape))
            .interactiveDismissDisabled(landscape)
            .environment(\.inFocus, true).environment(\.focusMine, isMine)
            .overlay(alignment: .topTrailing) { CloseMark(disc: overCover || landscape || zoomed, action: leave).padding(.top, landscape ? 12 : 0) }
            .background(Color.surface2.ignoresSafeArea())
            .onGeometryChange(for: Bool.self, of: { $0.size.width > $0.size.height }) { reacting.open = nil; landscape = $0 }
            // Closed only once the turn has finished: any sooner and the feed shows still laid out sideways.
            .background(TurnedBack(starts: { closing = true; Orientation.allow(.portrait) }, ended: close).ignoresSafeArea())
            .simultaneousGesture(SpatialTapGesture(coordinateSpace: .global).onEnded {  // a tap anywhere else folds the open row, as on the feed
                if reacting.open != nil, reacting.outside($0.location) { reacting.open = nil }
            })
            .onAppear { reacting.focusing = true }
            .onDisappear { reacting.focusing = false; reacting.open = nil }
            .accessibilityAction(.escape, leave)
    }

    private var overCover: Bool { if case .music = focus.moment.body { true } else { false } }

    /// Turned, the interface comes back to portrait first and that closes focus.
    private func leave() {
        reacting.open = nil
        if landscape { Orientation.allow(.portrait, turnTo: .portrait) } else { close() }
    }

    private func close() {
        if let onClose { onClose() } else { dismiss() }
    }

    @ViewBuilder private var content: some View {
        let m = focus.moment
        switch m.body {
        case .photo(let image, let line): PhotoFocus(moment: m, image: image, line: line, landscape: landscape, closing: closing, zoomed: $zoomed)
        case .voice(let seconds, let line): VoiceFocus(moment: m, seconds: seconds, line: line, reading: focus.reading)
        case .music(let title, let artist, let art): SongFocus(moment: m, title: title, artist: artist, art: art)
        case .text(let title, let text): TextFocus(moment: m, title: title, text: text)
        case .spot: EmptyView()  // a spot has no focus: its row holds everything
        case .deleted: EmptyView()
        }
    }
}

/// A photo on the bare ground with its reactions at the foot. Pinch to look closer, pan while zoomed, double tap to fit again.
/// A landscape photo may be turned: then it fills the screen, and a tap shows the status bar instead of leaving.
private struct PhotoFocus: View {
    let moment: Moment, image: String, line: String?, landscape: Bool, closing: Bool
    @Binding var zoomed: Bool
    @Environment(\.leave) private var leave
    @Environment(\.reducedMotion) private var reduced
    @Environment(\.focusMine) private var mine
    @Environment(Reacting.self) private var reacting
    @State private var hint = false
    @State private var scale: CGFloat = 1
    @State private var kept: CGFloat = 1
    @State private var offset = CGSize.zero
    @State private var held = CGSize.zero
    @State private var size = CGSize.zero

    private var picture: UIImage? { moment.picture ?? UIImage(named: image) }
    private var wide: Bool { picture.map { $0.size.width > $0.size.height } ?? false }

    var body: some View {
        // Read at render, as for the status bar: the tap that folds an open row does nothing else.
        let folding = reacting.open != nil
        (picture.map { Image(uiImage: $0) } ?? Image(image)).resizable().scaledToFit()
            .accessibilityElement().accessibilityLabel("Photo by \(moment.by.name)").accessibilityValue(line ?? "")
            .accessibilityAddTraits(.isImage).accessibilityIdentifier("focus.photo")
            .onGeometryChange(for: CGSize.self, of: { $0.size }, action: { size = $0 })
            .scaleEffect(scale).offset(offset)
            // A frame of no height on the photo's bottom edge, so the hint hangs below it.
            .overlay(alignment: .bottom) { turnHint.fixedSize(horizontal: false, vertical: true).padding(.horizontal, 24).frame(height: 0, alignment: .top).offset(y: 4) }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(.rect)
            .onTapGesture(count: 2) { fit() }
            .gesture(TapGesture().onEnded { if !folding { leave.run() } }, including: landscape ? .subviews : .all)
            .gesture(MagnifyGesture().onChanged { scale = min(max(kept * $0.magnification, 1), 4); offset = clamped(offset) }
                .onEnded { _ in kept = scale; held = offset })
            .simultaneousGesture(DragGesture().onChanged { offset = clamped(CGSize(width: held.width + $0.translation.width, height: held.height + $0.translation.height)) }
                .onEnded { _ in held = offset }, including: scale > 1 ? .all : .subviews)
            .dragToLeave(scale == 1)
            .ignoresSafeArea(.container, edges: landscape ? .all : [])
            // In portrait the foot takes its own room under the photo; turned, the photo ignores it and the foot lies over the photo.
            // While zoomed it steps aside, so nothing lies over the photo being looked at.
            .safeAreaInset(edge: .bottom, spacing: 0) {
                // Not built when empty: accessibilityHidden would still make a nameless element of it.
                if !mine || !moment.reactions.isEmpty {
                    FocusReactions(moment: moment, overPhoto: landscape)
                        .padding(.horizontal, landscape ? 16 : 24).padding(.vertical, landscape ? 4 : 12)
                        .opacity(scale > 1 ? 0 : 1).allowsHitTesting(scale == 1).accessibilityHidden(scale > 1)
                }
            }
            .mediaStatusBar(landscape, backing: .surface2)
            .onChange(of: scale > 1) { zoomed = $1 }
            .onChange(of: landscape) { (scale, kept, offset, held) = (1, 1, .zero, .zero) }
            .onAppear { if wide { Orientation.allow(.allButUpsideDown) } }
            .onDisappear { Orientation.allow(.portrait, turnTo: .portrait) }
            .task {
                // Half a second after the 350ms opening has settled.
                try? await Task.sleep(for: .milliseconds(850))
                withAnimation(reduced ? nil : .easeOut(duration: 0.3)) { hint = true }
            }
    }

    /// The photo's own element, without the hint laid under it: that is a button of its own.
    @ViewBuilder private var turnHint: some View {
        if wide && !landscape && !closing && scale == 1 && hint {
            Button { Orientation.allow(.allButUpsideDown, turnTo: .landscapeRight) } label: {
                Label("Turn your phone", systemImage: "rectangle.landscape.rotate").font(.marker).foregroundStyle(.text2)
                    .multilineTextAlignment(.center)
                    .frame(minWidth: 44, minHeight: 44).contentShape(.rect)
            }
            .buttonStyle(PressStyle()).accessibilityIdentifier("focus.turn")
        }
    }

    /// A zoomed photo can be panned only as far as its own edges.
    private func clamped(_ o: CGSize) -> CGSize {
        let x = size.width * (scale - 1) / 2, y = size.height * (scale - 1) / 2
        return CGSize(width: min(max(o.width, -x), x), height: min(max(o.height, -y), y))
    }

    private func fit() {
        guard scale > 1 else { return }
        withAnimation(.bloomScale) { (scale, kept, offset, held) = (1, 1, .zero, .zero) }
    }
}

/// A transcript in Moment type; a bracketed part, like "[a blackbird sings]", is Text 2 italic.
func transcriptText(_ s: String) -> AttributedString {
    var a = AttributedString(s)
    for m in s.matches(of: /\[[^\]]*\]/) {
        guard let r = Range(m.range, in: a) else { continue }
        a[r].font = .body.italic()
        a[r].foregroundColor = Color.text2
    }
    return a
}

/// A voice moment, two ways: listening (the centred player) or reading (the long text's layout with a compact player row). One player under both, so switching never stops it.
private struct VoiceFocus: View {
    let moment: Moment, seconds: Int, line: String?
    @State private var reading: Bool
    @State private var player = FocusPlayer()
    @ScaledMetric private var measure = 580  // about 70 characters of Moment type
    @Environment(\.reducedMotion) private var reduced
    @Environment(\.scenePhase) private var scenePhase

    init(moment: Moment, seconds: Int, line: String?, reading: Bool) {
        (self.moment, self.seconds, self.line) = (moment, seconds, line)
        _reading = State(initialValue: reading)
    }

    private var length: Int { Int((player.duration > 0 ? player.duration : Double(seconds)).rounded()) }

    var body: some View {
        ZStack {
            if reading { readingLayout.transition(.opacity.animation(.easeOut(duration: 0.15).delay(0.1))) }
            else { listening.transition(.opacity.animation(.easeIn(duration: 0.1))) }
        }
        .animation(.easeOut(duration: 0.15), value: reading)
        .mediaStatusBar(!reading)
        .accessibilityElement(children: .contain).accessibilityLabel("Voice from \(moment.by.name), \(length) seconds").accessibilityIdentifier("focus")
        .task { await player.run(url: moment.audioURL ?? moment.audio.flatMap { Bundle.main.url(forResource: $0, withExtension: "m4a") }, fallback: Double(seconds), autoplay: !reading) }
        .onChange(of: scenePhase) { if scenePhase != .active { player.pause() } }
    }

    private var listening: some View {
        FocusColumn {
            Avatar(person: moment.by, size: 80, scales: false).padding(.top, 24)
            Text(moment.by.name).font(.momentTitle).foregroundStyle(.text1).padding(.top, 16)
            if let line {
                Text(line).font(.moment).foregroundStyle(.text1).multilineTextAlignment(.center).padding(.top, 8).padding(.horizontal, 32)
            }
            Waveform(seed: moment.id, bar: 3, height: 56, played: player.played(whole: reduced), playing: player.playing)
                .frame(width: 292).padding(.top, 32).accessibilityHidden(true)
            HStack {
                Text(clipTime(Int(player.elapsed))).foregroundStyle(.text1).accessibilityIdentifier("focus.elapsed")
                Spacer()
                Text(clipTime(length)).foregroundStyle(.text2)
            }
            .font(.nahCaption).frame(width: 292).padding(.top, 8)
            PlayDisc(playing: player.playing, action: player.toggle).padding(.top, 20)
            if moment.transcript != nil {
                Button { reading = true } label: {
                    Text("Read it").font(.label).foregroundStyle(.text2).padding(.vertical, 14).contentShape(.rect)
                }
                .buttonStyle(PressStyle()).padding(.vertical, -4).accessibilityIdentifier("focus.readit")
            }
            if let place = moment.place { Text(place).font(.nahCaption).foregroundStyle(.text2).padding(.top, 20) }
            FocusReactions(moment: moment).padding(.top, 20).padding(.horizontal, 24)
            Color.clear.frame(height: 24)  // inside the scroll, which then reaches the bottom edge
        }
    }

    private var readingLayout: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 12) {
                    Avatar(person: moment.by, size: 40, scales: false)
                    Text(moment.by.name).font(.name).foregroundStyle(.text1)
                }
                if let line { Text(line).font(.momentTitle).foregroundStyle(.text1).padding(.top, 16) }
                HStack(spacing: 12) {  // the feed's voice treatment, which plays here
                    Button(action: player.toggle) {
                        Image(systemName: player.playing ? "pause.fill" : "play.fill").font(.system(size: 14)).foregroundStyle(.text1)
                            .frame(width: 40, height: 40).background(.surface3, in: .circle)
                            .padding(2).contentShape(.circle)  // 44pt tap area
                    }
                    .buttonStyle(PressStyle()).padding(-2)
                    .accessibilityLabel(player.playing ? "Pause" : "Play").accessibilityIdentifier("focus.disc")
                    Waveform(seed: moment.id, played: player.played(whole: reduced), playing: player.playing).accessibilityHidden(true)
                    HStack(spacing: 0) {
                        Text(clipTime(Int(player.elapsed))).foregroundStyle(.text1).accessibilityIdentifier("focus.elapsed")
                        Text(" / \(clipTime(length))").foregroundStyle(.text2)
                    }
                    .font(.nahCaption).lineLimit(1).fixedSize()  // the waveform gives way, never the digits
                }
                .padding(.top, 16)
                if let transcript = moment.transcript {
                    Text(transcriptText(transcript)).font(.moment).lineSpacing(3).foregroundStyle(.text1).padding(.top, 16)
                        .accessibilityIdentifier("focus.transcript")
                }
                Text([clock24(moment.at), moment.place].compactMap { $0 }.joined(separator: " · "))
                    .font(.nahCaption).foregroundStyle(.text2).padding(.top, 24)
                FocusReactions(moment: moment).padding(.top, 16)
            }
            .frame(maxWidth: measure, alignment: .leading).frame(maxWidth: .infinity).padding(.horizontal, 24).padding(.vertical, 48)
        }
        .modifier(LeaveFromTop())
    }
}

/// A long text read on the bare ground: the whole of it, held to about 70 characters a line, scrolling as one column.
private struct TextFocus: View {
    let moment: Moment, title: String?, text: String
    @ScaledMetric private var measure = 580

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Text(moment.by.name).font(.name).foregroundStyle(.text1)
                if let title { Text(title).font(.momentTitle).foregroundStyle(.text1).padding(.top, 8) }
                Text(text).font(.moment).lineSpacing(3).foregroundStyle(.text1).padding(.top, 16)
                Text([clock24(moment.at), moment.place].compactMap { $0 }.joined(separator: " · "))
                    .font(.nahCaption).foregroundStyle(.text2).padding(.top, 24)
                FocusReactions(moment: moment).padding(.top, 16)
            }
            .frame(maxWidth: measure, alignment: .leading).frame(maxWidth: .infinity).padding(.horizontal, 24).padding(.vertical, 48)
        }
        .modifier(LeaveFromTop())
        .accessibilityElement(children: .contain).accessibilityLabel("Text from \(moment.by.name)").accessibilityIdentifier("focus")
    }
}

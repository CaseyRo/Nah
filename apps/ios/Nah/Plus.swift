import SwiftUI

enum MomentKind: CaseIterable, Identifiable {
    case text, voice, photo, music
    var id: Self { self }
    var name: String {
        switch self { case .text: "Text"; case .voice: "Voice"; case .photo: "Photo"; case .music: "Music" }
    }
    var symbol: String {
        switch self { case .text: "text.alignleft"; case .voice: "mic"; case .photo: "camera"; case .music: "music.note" }
    }
    var slot: Int { Self.allCases.firstIndex(of: self)! }  // 0, 30, 60, 90 degrees from straight out
}

/// Pomegranate Hover and a slight shrink while pressed, 150ms ease-out, no haptic.
private struct DiscStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .frame(width: 56, height: 56)
            .background(configuration.isPressed ? Color.pomegranateHover : Color.pomegranate, in: .circle)
            .shadow(color: Color.pomegranate.opacity(0.15), radius: 6, y: 4)
            .scaleEffect(configuration.isPressed ? 0.94 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

/// Overlaid above everything, in a bottom corner: the + and the four moment types that bloom from it.
struct PlusMenu: View {
    @Binding var isOpen: Bool
    let leftHand: Bool
    let me: Person
    /// A posted moment, handed over once the sheet has left.
    let onPost: (Moment) -> Void
    @State private var chosen: MomentKind?
    @State private var posting: Moment?
    @State private var landed = 0
    @Environment(\.accessibilityReduceMotion) private var systemReduce
    @AccessibilityFocusState private var focus: MomentKind?
    @AccessibilityFocusState private var plusFocused: Bool

    #if DEBUG
    private let reduce = UserDefaults.standard.bool(forKey: "reduceMotionDemo")
    #else
    private let reduce = false
    #endif
    private var noMotion: Bool { reduce || systemReduce }
    private var raised: Bool { isOpen || chosen != nil }  // the + stays a close mark and the dim stays while the sheet is up

    var body: some View {
        ZStack(alignment: leftHand ? .bottomLeading : .bottomTrailing) {
            Color.ink.opacity(raised ? 0.6 : 0).ignoresSafeArea()
                .contentShape(Rectangle())
                .onTapGesture { close() }
                .allowsHitTesting(isOpen)
                .accessibilityHidden(true)
                .animation(noMotion ? nil : .easeOut(duration: raised ? 0.3 : 0.25), value: raised)
            ZStack {
                ForEach(MomentKind.allCases) { item($0) }
                Button { isOpen ? close() : open() } label: {
                    ZStack {
                        Capsule().fill(Color.onPomegranate).frame(width: 24, height: 2.5)
                        Capsule().fill(Color.onPomegranate).frame(width: 2.5, height: 24)
                    }
                    .rotationEffect(.degrees(raised ? 45 : 0))
                    .animation(noMotion ? nil : .easeOut(duration: raised ? 0.3 : 0.25), value: raised)
                }
                .buttonStyle(DiscStyle())
                .accessibilityLabel("New moment")
                .accessibilityValue(isOpen ? "open" : "closed")
                .accessibilityIdentifier("plus")
                .accessibilityFocused($plusFocused)
            }
            .padding(24)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityElement(children: .contain)  // keeps the + its own 56pt element instead of the whole overlay
        .accessibilityAddTraits(isOpen ? .isModal : [])
        .accessibilityAction(.escape) { if isOpen { close() } }
        .sensoryFeedback(.impact(flexibility: .soft), trigger: landed)
        .sheet(item: $chosen, onDismiss: {
            if let m = posting { posting = nil; onPost(m) }
        }) { kind in
            Composer(kind: kind, me: me, onPost: { posting = $0; chosen = nil }, onClose: { chosen = nil })
                .task { try? await Task.sleep(for: .milliseconds(400)); landed += 1 }  // when the sheet lands
        }
        #if DEBUG
        .task { await demo() }
        #endif
    }

    private func open() {
        isOpen = true
        focus = .text
    }

    private func close() {
        isOpen = false
        plusFocused = true
    }

    private func item(_ kind: MomentKind) -> some View {
        let out = isOpen || chosen == kind
        let angle = Double(kind.slot) * 30 * .pi / 180
        let dx = (leftHand ? 1 : -1) * 120 * cos(angle), dy = -120 * sin(angle)
        let delay = 0.036 * Double(kind.slot)
        // Out: the bloom spring, one after another. Back: the settle spring, or 200ms when another item was chosen.
        let move: Animation? = noMotion ? nil : out ? .spring(response: 0.48, dampingFraction: 0.8).delay(delay)
            : chosen != nil ? .easeOut(duration: 0.2) : .spring(response: 0.25, dampingFraction: 1)
        return Button { choose(kind) } label: {
            SwiftUI.Circle().fill(.surface1).overlay { SwiftUI.Circle().stroke(.surface4, lineWidth: 1) }
                .overlay { Image(systemName: kind.symbol).font(.system(size: 22)).foregroundStyle(.text1) }
                .frame(width: 48, height: 48)
                .scaleEffect(chosen == kind ? 1.1 : 1)
                .frame(width: 56, height: 56)
                .overlay { label(kind, out: out) }
                // The label fades in over the last 120ms of the bloom.
                .animation(noMotion ? nil : out ? .easeOut(duration: 0.12).delay(delay + 0.36) : .easeOut(duration: 0.1), value: out)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .offset(x: out ? dx : 0, y: out ? dy : 0)
        .opacity(out ? 1 : 0)
        .animation(move, value: out)
        .animation(noMotion ? nil : .easeOut(duration: 0.2), value: chosen)
        .allowsHitTesting(isOpen)
        .accessibilityHidden(!isOpen)
        .accessibilityLabel(kind.name)
        .accessibilityIdentifier("plus.\(kind.name.lowercased())")
        .accessibilityFocused($focus, equals: kind)
    }

    /// The label turns around its disc with the disc's place on the arc, 12pt off the disc's edge (36pt from its centre).
    @ViewBuilder private func label(_ kind: MomentKind, out: Bool) -> some View {
        // Only there while the item is out: a closed menu has no invisible white text for anything to read.
        if out {
            let reach: CGFloat = 36, angle = Double(kind.slot) * 30 * .pi / 180, lift = reach * sin(angle)
            let left = leftHand, music = kind == .music  // read here: the guides run off the main actor
            Text(kind.name).font(.label).foregroundStyle(Color.onPomegranate).fixedSize()
                .contentShape(Rectangle().inset(by: -6))
                .alignmentGuide(HorizontalAlignment.center) { d in
                    if music { return d.width / 2 }
                    let low = max(0, lift - d.height / 2)  // how far the label's lower edge is above the disc's centre
                    let x = (reach * reach - low * low).squareRoot()
                    return left ? -x : d.width + x
                }
                .alignmentGuide(VerticalAlignment.center) { d in music ? d.height + reach : d.height / 2 + lift }
                .transition(.opacity)
                .accessibilityHidden(true)
        }
    }

    private func choose(_ kind: MomentKind) {
        isOpen = false
        chosen = kind
    }

    #if DEBUG
    /// `-demoPlus YES`: open, hold, close, open, choose Voice, dismiss, for recordings.
    private func demo() async {
        func wait(_ s: Double) async { try? await Task.sleep(for: .seconds(s)) }
        // `-demoComposer text|photo|music` opens that composer; `-demoPosted YES` posts a moment of mine, for stills.
        if let k = UserDefaults.standard.string(forKey: "demoComposer"), let kind = MomentKind.allCases.first(where: { $0.name.lowercased() == k }) {
            await wait(1); choose(kind)
        }
        if UserDefaults.standard.bool(forKey: "demoPosted") {
            await wait(1.5)
            onPost(Moment(id: 99, by: me, at: .now, body: .text(title: nil, "Coffee on the balcony again."), place: "Home"))
        }
        guard UserDefaults.standard.bool(forKey: "demoPlus") else { return }
        await wait(1.5); open()
        await wait(2); close()
        await wait(1.5); open()
        await wait(1.5); choose(.voice)
        await wait(3); chosen = nil
    }
    #endif
}

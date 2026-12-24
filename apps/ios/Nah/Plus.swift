import SwiftUI

enum MomentKind: CaseIterable, Identifiable {
    case text, photo, spot, audio
    var id: Self { self }
    var name: String {
        switch self { case .text: "Text"; case .photo: "Image"; case .spot: "Spot"; case .audio: "Audio" }
    }
    var symbol: String {
        switch self { case .text: "text.alignleft"; case .photo: "camera"; case .spot: "mappin"; case .audio: "waveform" }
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
    /// Your circle, for who is with you at a spot.
    let people: [Person]
    /// A posted moment, handed over once the composer has left.
    let onPost: (Moment) -> Void
    @State private var chosen: MomentKind?
    @State private var posting: Moment?
    @State private var landed = 0
    @State private var topWidth: CGFloat = 0  // the label straight up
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
                .accessibilityActivationPoint(.center)  // left to the system it can be a corner, off the disc, when a row's photo lies under it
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
        .sheet(item: composer(fullScreen: false), onDismiss: handOver) { compose($0) }
        .fullScreenCover(item: composer(fullScreen: true), onDismiss: handOver) { compose($0) }
        #if DEBUG
        .task { await demo() }
        #endif
    }

    /// Writing takes the full screen; the other kinds are sheets.
    private func composer(fullScreen: Bool) -> Binding<MomentKind?> {
        Binding { chosen.flatMap { ($0 == .text) == fullScreen ? $0 : nil } } set: { chosen = $0 }
    }

    private func compose(_ kind: MomentKind) -> some View {
        Composer(kind: kind, me: me, people: people, onPost: { posting = $0; chosen = nil }, onClose: { chosen = nil })
            .task { try? await Task.sleep(for: .milliseconds(400)); landed += 1 }  // when it lands
    }

    private func handOver() {
        if let m = posting { posting = nil; onPost(m) }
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
                .contentShape(Rectangle())  // before the overlay, so the label stays tappable
                .overlay {
                    // The label fades in over the last 120ms of the bloom. On the label alone: on the disc it would replace the spring.
                    label(kind, out: out).animation(noMotion ? nil : out ? .easeOut(duration: 0.12).delay(delay + 0.36) : .easeOut(duration: 0.1), value: out)
                }
                // Only the drawing travels. The button is at its place from the start, so a tap during the bloom reaches it.
                .offset(x: out ? 0 : -dx, y: out ? 0 : -dy)
                .opacity(out ? 1 : 0)
                .animation(move, value: out)
                .animation(noMotion ? nil : .easeOut(duration: 0.2), value: chosen)
                .background { Color.clear.contentShape(Rectangle()) }
        }
        .buttonStyle(.plain)
        .contentShape(.accessibility, SwiftUI.Circle())  // VoiceOver's frame stays on the disc, not the disc and word together
        .accessibilityActivationPoint(.center)
        .offset(x: dx, y: dy)
        .allowsHitTesting(isOpen)
        .accessibilityHidden(!isOpen)
        .accessibilityLabel(kind.name)
        .accessibilityIdentifier("plus.\(kind.name.lowercased())")
        .accessibilityFocused($focus, equals: kind)
    }

    /// The label turns around its disc with the disc's place on the arc, its near edge or corner 36pt from the disc's centre (12pt off the disc).
    @ViewBuilder private func label(_ kind: MomentKind, out: Bool) -> some View {
        let reach: CGFloat = 36
        // How far the label's lower edge sits above the disc's centre: Image a little, Spot more. Anchored there, it clears the disc at any text size.
        let low: CGFloat = kind == .photo ? 9 : kind == .spot ? 22 : 0
        let across = (reach * reach - low * low).squareRoot()
        let anchor: Alignment = kind == .audio ? .bottom : kind == .text ? (leftHand ? .leading : .trailing) : (leftHand ? .bottomLeading : .bottomTrailing)
        // At the largest text sizes "Audio" is wider than the room to the screen's edge: it moves inwards, and up to stay clear of "Spot".
        let inward = max(0, topWidth / 2 - 44)
        // A zero-size frame at the anchor point, the label hanging out of it away from the disc.
        Color.clear.frame(width: 0, height: 0)
            .overlay(alignment: anchor) {
                // Only there while the item is out: a closed menu has no invisible white text for anything to read.
                if out {
                    Text(kind.name).font(.label).foregroundStyle(Color.onPomegranate).fixedSize()
                        .contentShape(Rectangle().inset(by: -6))
                        .onGeometryChange(for: CGFloat.self, of: { $0.size.width }, action: { if kind == .audio { topWidth = $0 } })
                        .transition(.opacity)
                        .accessibilityHidden(true)
                }
            }
            .offset(x: kind == .audio ? (leftHand ? inward : -inward) : leftHand ? across : -across,
                    y: kind == .audio ? -reach - (inward > 0 ? 32 : 0) : -low)
    }

    private func choose(_ kind: MomentKind) {
        isOpen = false
        chosen = kind
    }

    #if DEBUG
    /// `-demoPlus YES`: open, hold, close, open, choose Audio, dismiss, for recordings.
    private func demo() async {
        func wait(_ s: Double) async { try? await Task.sleep(for: .seconds(s)) }
        // `-demoComposer text|image|spot|audio` opens that composer; `-demoPosted YES` posts a moment of mine, for stills.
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
        await wait(1.5); choose(.audio)
        await wait(3); chosen = nil
    }
    #endif
}

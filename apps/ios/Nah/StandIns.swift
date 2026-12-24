import SwiftUI

// Faces and the drawn stand-ins for the reaction art.

struct Avatar: View {
    let person: Person
    let size: CGFloat
    /// The face on the rail keeps its size at every text size: the lane is fixed.
    var scales = true
    @ScaledMetric(relativeTo: .body) private var scale = 1

    var body: some View {
        let side = size * (scales ? scale : 1)
        if let image = person.picture.map(Image.init(uiImage:)) ?? person.face.map({ Image($0) }) {
            image.resizable().scaledToFill().frame(width: side, height: side).clipShape(.circle)
                .overlay { SwiftUI.Circle().strokeBorder(Color.photoEdge, lineWidth: 0.5) }
                .accessibilityHidden(true)  // the name is beside it
        } else {
            Text(person.ownName.prefix(1))
                .font(size < 32 ? .caption2.weight(.semibold) : size < 64 ? .footnote.weight(.semibold) : .title.weight(.semibold))
                .foregroundStyle(.ink)
                .dynamicTypeSize(...(scales ? DynamicTypeSize.accessibility5 : .xxxLarge))  // larger, an initial outgrows a face of a fixed size
                .frame(width: side, height: side)
                .background(.pomegranateLight, in: .circle)
                .accessibilityHidden(true)  // as the pictures: the name is beside it
        }
    }
}

/// Every pressable thing scales to 0.97 over 150ms on press and springs back.
struct PressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(configuration.isPressed ? .easeOut(duration: 0.15) : .spring(response: 0.25, dampingFraction: 1), value: configuration.isPressed)
    }
}

/// What the feed keeps for reacting, for the session only (mocked; nothing is stored or sent): your reaction on each moment, and the one row that is open.
@Observable final class Reacting {
    var mine: [Int: Reaction] = [:]
    var open: Int?
    /// Focus is open: its reaction row, not the feed's row behind it, answers to `open`.
    var focusing = false
    /// A person's page is up: its rows answer, not the feed's behind it.
    var paged = false
    /// Where the open row's disc and row are on screen, so a tap anywhere else can fold it.
    @ObservationIgnored var disc = CGRect.zero
    @ObservationIgnored var row = CGRect.zero
    func outside(_ p: CGPoint) -> Bool { !disc.insetBy(dx: -6, dy: -6).contains(p) && !row.contains(p) }
}

extension Reaction {
    var label: String {
        switch self { case .smile: "Smile"; case .wink: "Wink"; case .sad: "Sad"; case .wow: "Wow"; case .love: "Love" }
    }
}

/// 0.94 and Surface 2 over 150ms while pressed; the 44pt hit zone never moves.
private struct DiscStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .frame(width: 32, height: 32)
            .background(configuration.isPressed ? Color.surface2 : Color.surface1, in: .circle)
            .overlay { SwiftUI.Circle().strokeBorder(Color.surface4, lineWidth: 1) }
            .scaleEffect(configuration.isPressed ? 0.94 : 1)
            .animation(configuration.isPressed ? .easeOut(duration: 0.15) : .settle, value: configuration.isPressed)
            .padding(6).contentShape(.circle)  // the 44pt tap area
    }
}

/// One deliberate tap at the foot: the pill grows out of the disc, five reactions travel out along the foot line, one slides back into the disc and stays (board 06).
struct ReactionButton: View {
    let id: Int
    let motion: Bool
    /// In a song's focus the disc is a pill with its name, and the row covers the width of both actions.
    var wide: (pill: CGFloat, row: CGFloat)?
    /// The pill's glyph, from its leading edge: where the chosen one lands.
    @State private var glyph: CGFloat = 16
    /// The height of the button under the row: a wide row is never lower than the pill it covers.
    @State private var tall: CGFloat = 56
    /// A wide row lies over its button, so it is switched on and off whole, never faded: on before it grows, off after it has folded.
    @State private var solid = false
    @Environment(Reacting.self) private var feed
    /// The pill is out; false is folded behind the disc. The pill is opaque the whole way, so nothing shows through it.
    @State private var pill = false
    /// The reactions at their places; the others are folded behind the disc. Every change here is an explicit animation, so a reaction's own curve never leaks into another's.
    @State private var out: Set<Int> = []
    /// The four not chosen, fading together.
    @State private var fading = false
    /// What the disc shows leaves as the chosen reaction arrives.
    @State private var outgoing = false
    @State private var busy = false
    @State private var flying: Reaction?
    /// The chosen reaction, drawn over the disc for its whole travel (the row sits behind the disc); it is placed at its slot first, then flies to the disc.
    @State private var shown: Reaction?
    @State private var grow: CGFloat = 1
    @State private var landed = 0
    @AccessibilityFocusState private var focus: Reaction?
    @AccessibilityFocusState private var onDisc: Bool

    @Environment(\.inFocus) private var inFocus
    @Environment(\.onPage) private var onPage
    private var isOpen: Bool { feed.open == id && feed.focusing == inFocus && (inFocus || feed.paged == onPage) }
    private var mine: Reaction? { feed.mine[id] }
    private var width: CGFloat { wide?.row ?? 228 }
    private var height: CGFloat { wide == nil ? 44 : tall }
    private var step: CGFloat { (width - 8) / 5 }
    /// From the button's leading edge: its middle, where its glyph rests, and each reaction's place in the row.
    private var middle: CGFloat { wide.map { $0.pill / 2 } ?? 16 }
    private var rest: CGFloat { wide == nil ? 16 : glyph }
    private func slot(_ i: Int) -> CGFloat { (wide == nil ? 40 : 4) + step * (CGFloat(i) + 0.5) }

    var body: some View {
        styled(Button {
            guard !busy else { return }
            Task { feed.open = isOpen ? nil : id }  // after a tap-outside fold on the same touch, so it cannot undo this
        } label: {
            let icon = ZStack {
                if let mine {
                    ReactionFace(reaction: mine).transition(.scale(scale: 0.6).combined(with: .opacity))
                } else {
                    Image(systemName: "heart").font(.system(size: wide == nil ? 15 : 19)).foregroundStyle(.text2).transition(.scale(scale: 0.6).combined(with: .opacity))
                }
            }
            .opacity(outgoing ? 0 : 1)
            if wide == nil {
                icon
            } else {
                HStack(spacing: 8) {
                    icon.frame(width: 22, height: 22)
                        .onGeometryChange(for: CGFloat.self, of: { $0.frame(in: .named("react")).midX }) { glyph = $0 }
                    ZStack(alignment: .leading) {  // as wide as the longest name, so the glyph stays put
                        ForEach(Reaction.allCases, id: \.self) { Text($0.label).hidden() }
                        Text(mine?.label ?? "React")
                    }
                    .font(.label).foregroundStyle(.text1)
                }
            }
        })
        .coordinateSpace(.named("react"))
        .onGeometryChange(for: CGFloat.self, of: { max(56, $0.size.height) }) { tall = $0 }
        .accessibilityLabel(mine.map { "Reacted with \($0.label)" } ?? "React")
        .accessibilityFocused($onDisc)
        .onGeometryChange(for: CGRect.self, of: { isOpen ? $0.frame(in: .global) : .zero }) { if isOpen { feed.disc = $0 } }
        .background(alignment: .leading) { if wide == nil { row } }  // behind the disc, so everything comes out from under it
        .overlay(alignment: .leading) { if wide != nil { row } }  // over both pills
        .overlay {
            if let shown {
                ReactionFace(reaction: shown).scaleEffect(26 / 22 * grow).allowsHitTesting(false)
                    .offset(x: (flying == nil ? slot(Reaction.allCases.firstIndex(of: shown) ?? 0) : rest) - middle)
            }
        }
        .zIndex(1)  // over what is beside it
        .sensoryFeedback(.impact(flexibility: .soft), trigger: landed)
        .onChange(of: isOpen) { _, open in
            guard !busy else { return }
            if open { unfold(); focus = mine ?? .smile } else { fold(); onDisc = true }
        }
    }

    @ViewBuilder private func styled(_ button: some View) -> some View {
        if let wide { button.buttonStyle(PillStyle(width: wide.pill)).accessibilityIdentifier("focus.react") } else { button.buttonStyle(DiscStyle()).padding(-6) }
    }

    private var row: some View {
        ZStack(alignment: .leading) {
            Capsule().fill(.surface1).overlay { Capsule().strokeBorder(Color.toastEdge, lineWidth: 1) }
                .shadow(color: pill ? Color.clockShadow : .clear, radius: 8, y: 4)
                .frame(width: pill ? width : wide?.pill ?? 32, height: pill || wide != nil ? height : 32)  // the button's size, then the pill
                .offset(x: pill || wide != nil ? 0 : -36)
                .animation(nil) { $0.opacity(solid || wide == nil ? 1 : 0) }
            HStack(spacing: 0) {
                ForEach(Array(Reaction.allCases.enumerated()), id: \.offset) { item($0.offset, $0.element) }
            }
            .padding(.horizontal, 4)
        }
        .frame(width: width, height: height)
        .offset(x: wide == nil ? 36 : 0)  // 4pt clear of the disc
        .onGeometryChange(for: CGRect.self, of: { isOpen ? $0.frame(in: .global) : .zero }) { if isOpen { feed.row = $0 } }
        .allowsHitTesting(isOpen)
        .accessibilityHidden(!isOpen)
        .accessibilityElement(children: .contain).accessibilityLabel("Reactions")
        .accessibilityAction(.escape) { feed.open = nil }
    }

    private func item(_ i: Int, _ r: Reaction) -> some View {
        let isFlying = flying == r, home = out.contains(i) && !isFlying
        return Button { choose(r) } label: {
            ZStack {
                if mine == r { SwiftUI.Circle().fill(.surface3).frame(width: 36, height: 36) }  // the current one
                ReactionFace(reaction: r).scaleEffect(26 / 22 * (isFlying ? grow : home ? 1 : 0.5))
            }
            .frame(width: step, height: height).contentShape(.rect)
        }
        .buttonStyle(PressStyle())
        .offset(x: home ? 0 : rest - slot(i))
        // The flying one is drawn over the disc instead; folded ones hide behind the disc, or over a pill are not drawn.
        .opacity(isFlying || fading || (wide != nil && !out.contains(i)) ? 0 : 1)
        .accessibilityLabel(r.label)
        .accessibilityAddTraits(mine == r ? .isSelected : [])
        .accessibilityFocused($focus, equals: r)
    }

    /// The one you tapped slides into the disc, growing to 1.2 on the way and settling to 22pt; the disc's old glyph fades out over 80ms before the traveller reaches it. The haptic is the landing. The same one again takes it back.
    private func choose(_ r: Reaction) {
        let take = mine == r
        busy = true; feed.open = nil
        if take || !motion { fold() } else {
            unseen { shown = r }
            animate(.easeInOut(duration: 0.25)) { flying = r; pill = false }  // the pill folds in step with the reaction that slides in
            animate(.easeOut(duration: 0.15)) { fading = true }  // the four others, together
        }
        Task {
            if take {
                withAnimation(motion ? .settle : nil) { feed.mine[id] = nil }
            } else {
                if motion {
                    withAnimation(.easeOut(duration: 0.125)) { grow = 1.2 }
                    try? await Task.sleep(for: .milliseconds(90))
                    withAnimation(.easeOut(duration: 0.08)) { outgoing = true }  // the old glyph is gone before the traveller reaches it
                    try? await Task.sleep(for: .milliseconds(35))
                    withAnimation(.easeOut(duration: 0.125)) { grow = 22 / 26 }
                    try? await Task.sleep(for: .milliseconds(125))
                }
                unseen { feed.mine[id] = r; flying = nil; shown = nil; outgoing = false; solid = false }
                landed += 1
            }
            try? await Task.sleep(for: .milliseconds(200))  // the pill has folded
            unseen { out = []; fading = false; grow = 1; busy = false }
            onDisc = true
        }
    }

    private func animate(_ a: Animation, _ change: () -> Void) { withAnimation(motion ? a : nil, change) }

    /// The pill grows from the disc on the bloom spring; the reactions follow it out one by one, 30ms apart, Smile first.
    private func unfold() {
        solid = true
        animate(.bloomScale) { pill = true }
        Task {
            for i in 0..<5 {
                guard isOpen, !busy else { return }
                animate(.bloom) { _ = out.insert(i) }
                if motion { try? await Task.sleep(for: .milliseconds(30)) }
            }
        }
    }

    private func fold() {
        withAnimation(motion ? .easeInOut(duration: 0.25) : nil) { pill = false } completion: { if !pill { solid = false } }
        animate(.easeOut(duration: 0.25)) { out = [] }
    }

    private func unseen(_ change: () -> Void) {
        var t = Transaction(); t.disablesAnimations = true
        withTransaction(t, change)
    }
}

struct ReactionFace: View {
    let reaction: Reaction

    var body: some View {
        if reaction == .love {
            ZStack {
                Image(systemName: "heart.fill").foregroundStyle(.pomegranate)
                Image(systemName: "heart").foregroundStyle(.ink)
            }
            .font(.system(size: 20, weight: .semibold))
            .frame(width: 22, height: 22)
        } else {
            Canvas { c, _ in
                let face = Path(ellipseIn: CGRect(x: 0.75, y: 0.75, width: 20.5, height: 20.5))
                c.fill(face, with: .color(.pomegranateTint))
                c.stroke(face, with: .color(.ink), lineWidth: 1.5)
                func eye(_ x: CGFloat) {
                    c.fill(Path(ellipseIn: CGRect(x: x - 1.2, y: 7.8, width: 2.4, height: 2.4)), with: .color(.ink))
                }
                func curve(_ y: CGFloat, _ bend: CGFloat) {
                    var p = Path()
                    p.move(to: CGPoint(x: 6.5, y: y))
                    p.addQuadCurve(to: CGPoint(x: 15.5, y: y), control: CGPoint(x: 11, y: y + bend))
                    c.stroke(p, with: .color(.ink), style: StrokeStyle(lineWidth: 1.5, lineCap: .round))
                }
                eye(7.5)
                if reaction == .wink {
                    var p = Path()
                    p.move(to: CGPoint(x: 12.8, y: 9))
                    p.addLine(to: CGPoint(x: 16.2, y: 9))
                    c.stroke(p, with: .color(.ink), style: StrokeStyle(lineWidth: 1.5, lineCap: .round))
                } else {
                    eye(14.5)
                }
                switch reaction {
                case .sad: curve(16, -4)
                case .wow:
                    c.stroke(Path(ellipseIn: CGRect(x: 9, y: 12.5, width: 4, height: 5)), with: .color(.ink), lineWidth: 1.5)
                default: curve(13, 5)
                }
            }
            .frame(width: 22, height: 22)
        }
    }
}

/// Bar heights (0.1 to 1) shaped like speech: phrases that swell and fall, split by short pauses. The same for a seed, every launch.
nonisolated func speechBars(seed: Int, count: Int) -> [Double] {
    var state = UInt64(truncatingIfNeeded: seed) &* 2862933555777941757 &+ 3037000493
    func next() -> Double {  // an LCG, since Swift's own hashing changes every launch
        state = state &* 6364136223846793005 &+ 1442695040888963407
        return Double(state >> 40) / Double(1 << 24)
    }
    var bars: [Double] = []
    while bars.count < count {
        let length = 5 + Int(next() * 7), peak = 0.55 + 0.45 * next()
        for i in 0..<length { bars.append(max(0.15, peak * sin(.pi * (Double(i) + 0.5) / Double(length)) * (0.65 + 0.35 * next()))) }
        bars += Array(repeating: 0.1, count: 1 + Int(next() * 3))
    }
    return Array(bars.prefix(count))
}

struct Waveform: View {
    let seed: Int
    /// 2pt bars and Text 2 on the feed; in focus 3pt bars, Text 3 at rest and Pomegranate up to `played` (0 to 1) only while it plays.
    var bar: CGFloat = 2
    var height: CGFloat = 28
    var played: Double?
    var playing = false

    var body: some View {
        Canvas { c, size in
            let bars = speechBars(seed: seed, count: Int(size.width / 5))
            for (i, level) in bars.enumerated() {
                let h = size.height * level, x = CGFloat(i) * 5
                let color: Color = played == nil ? .text2 : playing && (x + bar / 2) / size.width < played! ? .pomegranate : .text3
                c.fill(Path(roundedRect: CGRect(x: x, y: (size.height - h) / 2, width: bar, height: h), cornerRadius: bar / 2), with: .color(color))
            }
        }
        .frame(height: height)
    }
}

/// Lays children out in rows, so reaction names wrap on a narrow phone or at large text sizes.
struct FlowLayout: Layout {
    var spacing: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        arrange(proposal.width ?? .infinity, subviews).size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for (s, p) in zip(subviews, arrange(bounds.width, subviews).points) {
            s.place(at: CGPoint(x: bounds.minX + p.x, y: bounds.minY + p.y), proposal: fit(s, bounds.width))
        }
    }

    /// Its own size, unless it is wider than a whole line: then it wraps.
    private func fit(_ s: LayoutSubview, _ width: CGFloat) -> ProposedViewSize {
        s.sizeThatFits(.unspecified).width > width ? ProposedViewSize(width: width, height: nil) : .unspecified
    }

    private func arrange(_ width: CGFloat, _ subviews: Subviews) -> (points: [CGPoint], size: CGSize) {
        var x: CGFloat = 0, y: CGFloat = 0, rowH: CGFloat = 0, maxX: CGFloat = 0
        var points: [CGPoint] = []
        for s in subviews {
            let sz = s.sizeThatFits(fit(s, width))
            if x > 0 && x + sz.width > width { x = 0; y += rowH + spacing; rowH = 0 }
            points.append(CGPoint(x: x, y: y))
            x += sz.width + spacing
            rowH = max(rowH, sz.height)
            maxX = max(maxX, x - spacing)
        }
        return (points, CGSize(width: maxX, height: y + rowH))
    }
}

/// A chip (DESIGN.md Chips): 36pt high in a 44pt target, Pomegranate Tint when chosen.
struct Chip: View {
    let title: String
    let on: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title).font(.label).foregroundStyle(on ? Color.ink : .text1)
                .padding(.horizontal, 14).padding(.vertical, 8).frame(minWidth: 44, minHeight: 36)
                .background(on ? Color.pomegranateTint : .surface1, in: .rect(cornerRadius: 18))
                .overlay { RoundedRectangle(cornerRadius: 18).strokeBorder(Color.surface4, lineWidth: 1) }
                .frame(minHeight: 44).contentShape(.rect)
                .animation(.easeInOut(duration: 0.2), value: on)
        }
        .buttonStyle(PressStyle()).accessibilityAddTraits(on ? .isSelected : [])
    }
}

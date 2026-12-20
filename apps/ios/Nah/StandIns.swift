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
        if let face = person.face {
            Image(face).resizable().scaledToFill().frame(width: side, height: side).clipShape(.circle)
                .overlay { SwiftUI.Circle().strokeBorder(Color.photoEdge, lineWidth: 0.5) }
                .accessibilityHidden(true)  // the name is beside it
        } else {
            Text(person.name.prefix(1))
                .font(size < 32 ? .caption2.weight(.semibold) : .footnote.weight(.semibold))
                .foregroundStyle(.ink)
                .frame(width: side, height: side)
                .background(.pomegranateLight, in: .circle)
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

struct ReactionButton: View {
    var body: some View {
        Button {} label: {
            Image(systemName: "heart")
                .font(.system(size: 15))
                .foregroundStyle(.text2)
                .frame(width: 32, height: 32)
                .background(.surface1, in: .circle)
                .overlay { SwiftUI.Circle().strokeBorder(Color.surface4, lineWidth: 1) }
                .padding(6).contentShape(.circle)  // the 44pt tap area
        }
        .buttonStyle(PressStyle()).padding(-6).accessibilityLabel("React")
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

    var body: some View {
        Canvas { c, size in
            let bars = speechBars(seed: seed, count: Int(size.width / 5))
            for (i, level) in bars.enumerated() {
                let h = size.height * level
                c.fill(Path(roundedRect: CGRect(x: CGFloat(i) * 5, y: (size.height - h) / 2, width: 2, height: h), cornerRadius: 1), with: .color(.text2))
            }
        }
        .frame(height: 28)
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
            s.place(at: CGPoint(x: bounds.minX + p.x, y: bounds.minY + p.y), proposal: .unspecified)
        }
    }

    private func arrange(_ width: CGFloat, _ subviews: Subviews) -> (points: [CGPoint], size: CGSize) {
        var x: CGFloat = 0, y: CGFloat = 0, rowH: CGFloat = 0, maxX: CGFloat = 0
        var points: [CGPoint] = []
        for s in subviews {
            let sz = s.sizeThatFits(.unspecified)
            if x > 0 && x + sz.width > width { x = 0; y += rowH + spacing; rowH = 0 }
            points.append(CGPoint(x: x, y: y))
            x += sz.width + spacing
            rowH = max(rowH, sz.height)
            maxX = max(maxX, x - spacing)
        }
        return (points, CGSize(width: maxX, height: y + rowH))
    }
}

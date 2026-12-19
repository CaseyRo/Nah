import SwiftUI

// Everything here is drawn in code and stands in for real faces, photos, artwork and reaction art.

struct Avatar: View {
    let person: Person
    let size: CGFloat
    @ScaledMetric(relativeTo: .body) private var scale = 1

    var body: some View {
        Text(person.name.prefix(1))
            .font(size < 32 ? .caption2.weight(.semibold) : .footnote.weight(.semibold))
            .foregroundStyle(.ink)
            .frame(width: size * scale, height: size * scale)
            .background(.pomegranateLight, in: .circle)
    }
}

struct ReactionButton: View {
    var body: some View {
        Image(systemName: "heart")
            .font(.system(size: 15))
            .foregroundStyle(.text2)
            .frame(width: 32, height: 32)
            .background(.surface1, in: .circle)
            .overlay { SwiftUI.Circle().strokeBorder(Color.surface4, lineWidth: 1) }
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

struct Waveform: View {
    let seed: Int

    var body: some View {
        Canvas { c, size in
            for i in 0..<Int(size.width / 5) {
                let h = size.height * (0.25 + 0.75 * abs(sin(Double(i) * 0.55 + Double(seed)) * cos(Double(i) * 0.21)))
                let bar = Path(roundedRect: CGRect(x: CGFloat(i) * 5, y: (size.height - h) / 2, width: 2, height: h), cornerRadius: 1)
                c.fill(bar, with: .color(.text2))
            }
        }
        .frame(height: 28)
    }
}

/// A sky, a sea and a sun (photos), or a starry night (artwork).
struct Placeholder: View {
    let seed: Int
    let night: Bool

    var body: some View {
        Canvas { c, size in
            let s = night ? Stand.night(seed) : Stand.day(seed)
            let full = Path(CGRect(origin: .zero, size: size))
            c.fill(full, with: .linearGradient(Gradient(colors: s.sky), startPoint: .zero, endPoint: CGPoint(x: 0, y: size.height)))
            if night {
                for i in 0..<14 {
                    let x = abs(sin(Double(i * 12 + seed))) * size.width, y = abs(sin(Double(i * 5 + seed * 3))) * size.height * 0.7
                    c.fill(Path(ellipseIn: CGRect(x: x, y: y, width: 1.5, height: 1.5)), with: .color(s.sun))
                }
                return
            }
            let horizon = size.height * 0.62, r = size.height * 0.11
            let cx = size.width * (0.3 + 0.12 * Double(seed % 4))
            c.fill(Path(ellipseIn: CGRect(x: cx - r, y: horizon - r * 1.4, width: r * 2, height: r * 2)), with: .color(s.sun))
            c.fill(Path(CGRect(x: 0, y: horizon, width: size.width, height: size.height - horizon)), with: .color(s.sea))
        }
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

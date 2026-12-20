import SwiftUI

/// A photo or cover in a reserved frame: the frame is drawn first, the image fills it and is cropped, never stretched.
private struct Pic: View {
    let name: String
    var body: some View {
        Color.surface3.overlay { Image(name).resizable().scaledToFill() }
    }
}

struct MomentPhoto: View {
    let image: String

    var body: some View {
        let shape = UnevenRoundedRectangle(topLeadingRadius: 8, bottomLeadingRadius: 8)
        Pic(name: image)
            .aspectRatio(310.0 / 206.0, contentMode: .fit)
            .clipShape(shape)
            // Wider than the photo so the hairline of the bleeding right edge falls off screen.
            .overlay { shape.strokeBorder(Color.photoEdge, lineWidth: 0.5).padding(.trailing, -2) }
    }
}

/// A 64pt cover with a record peeking 22pt out of its sleeve; its centre label is cut from the cover.
struct RecordSleeve: View {
    let art: String

    var body: some View {
        ZStack(alignment: .leading) {
            ZStack {
                SwiftUI.Circle().fill(.ink)
                ForEach([14.0, 18, 22], id: \.self) { d in SwiftUI.Circle().stroke(.white.opacity(0.10), lineWidth: 0.5).frame(width: d * 2, height: d * 2) }
                Image(art).resizable().scaledToFill().frame(width: 20, height: 20).clipShape(.circle)
                SwiftUI.Circle().fill(.surface2).frame(width: 3, height: 3)
            }
            .frame(width: 58, height: 58).padding(.leading, 28)
            Pic(name: art).frame(width: 64, height: 64).clipShape(.rect(cornerRadius: 6))
                .overlay { RoundedRectangle(cornerRadius: 6).strokeBorder(Color.photoEdge, lineWidth: 0.5) }
        }
        .frame(width: 86, height: 64)
        .accessibilityHidden(true)
    }
}

/// A short stem, two leaves: a Shape, so a later stage can animate its trim.
struct Sprig: Shape {
    nonisolated func path(in r: CGRect) -> Path {
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: r.minX + x / 28 * r.width, y: r.minY + y / 40 * r.height) }
        var path = Path()
        path.move(to: p(14, 40)); path.addQuadCurve(to: p(14, 10.5), control: p(12, 26))
        for (from, tip, a, b) in [(p(13.3, 30), p(4, 22), p(4, 31), p(12, 21)), (p(13.6, 24), p(24, 17), p(24, 25), p(15, 16))] {
            path.move(to: from); path.addQuadCurve(to: tip, control: a); path.addQuadCurve(to: from, control: b)
        }
        return path
    }
}

/// The end of the feed: the sprig, a pomegranate on its stem.
struct EndOfFeedSprig: View {
    var body: some View {
        ZStack {
            Sprig().stroke(.text2, style: StrokeStyle(lineWidth: 1.5, lineCap: .round, lineJoin: .round))
            Canvas { c, _ in
                c.fill(Path(ellipseIn: CGRect(x: 10.5, y: 3.5, width: 7, height: 7)), with: .color(.pomegranate))
                var crown = Path()
                for (x0, x1, y1) in [(12.6, 12.0, 1.2), (14.0, 14.0, 0.6), (15.4, 16.0, 1.2)] {
                    crown.move(to: CGPoint(x: x0, y: 3.8)); crown.addLine(to: CGPoint(x: x1, y: y1))
                }
                c.stroke(crown, with: .color(.pomegranate), style: StrokeStyle(lineWidth: 1, lineCap: .round))
            }
        }
        .frame(width: 28, height: 40)
        .accessibilityHidden(true)
    }
}

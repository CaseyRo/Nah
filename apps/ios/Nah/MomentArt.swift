import SwiftUI

/// A photo or cover in a reserved frame: the frame is drawn first, the image fills it and is cropped, never stretched.
private struct Pic: View {
    let name: String
    /// A photo someone posted from their library; `name` is then not an asset.
    var picture: UIImage? = nil
    /// A window: the image is 12% taller than its frame and slides up to 6% either way, slower than the page.
    var drift = false

    var body: some View {
        Color.surface3.overlay {
            Color.clear.overlay { (picture.map { Image(uiImage: $0) } ?? Image(name)).resizable().scaledToFill().scaleEffect(drift ? 1.12 : 1) }
                .allowsHitTesting(false).accessibilityHidden(true)  // a tall picture runs past its frame: what is clipped away must not take taps or VoiceOver
                .visualEffect { c, p in
                    guard drift, let seen = p.bounds(of: .scrollView) else { return c.offset(y: 0) }
                    let u = min(max((seen.maxY - p.size.height / 2) / seen.height, 0), 1)  // 0 at the bottom of the feed, 1 at the top
                    return c.offset(y: (2 * u - 1) * 0.06 * p.size.height)
                }
        }
    }
}

struct MomentPhoto: View {
    let image: String
    var picture: UIImage? = nil
    let motion: Bool

    var body: some View {
        let shape = UnevenRoundedRectangle(topLeadingRadius: 8, bottomLeadingRadius: 8)
        Pic(name: image, picture: picture, drift: motion)
            .aspectRatio(310.0 / 206.0, contentMode: .fit)
            // 2pt wider than the photo, then clipped with it: no hairline on the bleeding right edge, at rest or pressed.
            .overlay { shape.strokeBorder(Color.photoEdge, lineWidth: 0.5).padding(.trailing, -2) }
            .clipShape(shape)
            .contentShape([.interaction, .accessibility], .rect)  // a tall picture is drawn past its frame; only what shows counts
    }
}

/// A 64pt cover with a record peeking 22pt out of its sleeve; its centre label is cut from the cover.
struct RecordSleeve: View {
    let art: String
    var picture: UIImage? = nil
    let motion: Bool

    var body: some View {
        ZStack(alignment: .leading) {
            ZStack {
                SwiftUI.Circle().fill(.recordDisc)
                SwiftUI.Circle().strokeBorder(.recordRim, lineWidth: 1)
                ForEach([14.0, 18, 22], id: \.self) { d in SwiftUI.Circle().stroke(.recordGroove, lineWidth: 0.5).frame(width: d * 2, height: d * 2) }
                SongCover(art: art, picture: picture).frame(width: 20, height: 20).clipShape(.circle)
                SwiftUI.Circle().fill(.surface2).frame(width: 3, height: 3)
            }
            .frame(width: 58, height: 58)
            .visualEffect { c, p in  // tucked behind the cover as the row enters, out to its 22pt peek once its top is 35% up
                let e = motion ? entered(p, span: 0.35 * (p.bounds(of: .scrollView)?.height ?? 600)) : 1
                return c.rotationEffect(.degrees(-140 * (1 - e))).offset(x: -25 * (1 - e))
            }
            .padding(.leading, 28)
            SongCover(art: art, picture: picture).frame(width: 64, height: 64).clipShape(.rect(cornerRadius: 6))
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
    /// Reduce Motion: shown drawn.
    let still: Bool
    @State private var trim: CGFloat = 0
    @State private var fruit: CGFloat = 0
    @State private var started = false

    var body: some View {
        ZStack {
            Sprig().trim(from: 0, to: still ? 1 : trim).stroke(.text2, style: StrokeStyle(lineWidth: 1.5, lineCap: .round, lineJoin: .round))
                .opacity(still || trim > 0 ? 1 : 0)  // a zero-length trim would still leave a round dot
            Canvas { c, _ in
                c.fill(Path(ellipseIn: CGRect(x: 10.5, y: 3.5, width: 7, height: 7)), with: .color(.pomegranate))
                var crown = Path()
                for (x0, x1, y1) in [(13.0, 12.4, 2.2), (14.0, 14.0, 1.6), (15.0, 15.6, 2.2)] {
                    crown.move(to: CGPoint(x: x0, y: 3.9)); crown.addLine(to: CGPoint(x: x1, y: y1))
                }
                c.stroke(crown, with: .color(.pomegranate), style: StrokeStyle(lineWidth: 1, lineCap: .round))
            }
            .scaleEffect(still ? 1 : fruit, anchor: UnitPoint(x: 0.5, y: 0.175))
        }
        .frame(width: 28, height: 40)
        .accessibilityHidden(true)
        .onScrollVisibilityChange(threshold: 0.5) { visible in  // once per launch, when the end of the feed first comes into view
            guard visible, !started, !still else { return }
            started = true
            debugFlag(3, true)
            withAnimation(.easeOut(duration: 0.9)) { trim = 1 }
            withAnimation(Animation.bloomScale.delay(0.9)) { fruit = 1 }
        }
    }
}

import SwiftUI

/// How far a view has come in from the scroll view's bottom edge: 0 while its top is on the edge, 1 once it is `lead + span` above it, on an ease-out curve.
/// Read inside `visualEffect`, so scrolling never causes a layout pass.
nonisolated func entered(_ p: GeometryProxy, lead: CGFloat = 0, span: CGFloat) -> CGFloat {
    let t = min(max(((p.bounds(of: .scrollView)?.maxY ?? .infinity) - lead) / span, 0), 1)
    return 1 - pow(1 - t, 3)
}

extension View {
    /// A face (or bead) on the rail: scale 0.55 and opacity 0 grow to 1 over the first 64pt of entry, ring included.
    /// `landed` is false only for the arriving moment, which lands on a spring instead of with the scroll.
    func landing(_ motion: Bool, landed: Bool = true) -> some View {
        visualEffect { c, p in
            let e = !motion ? 1 : landed ? entered(p, span: 64) : 0
            return c.scaleEffect(0.55 + 0.45 * e).opacity(e)
        }
    }

    /// The words (or a time label) follow the face: they rise from 14pt below and fade up from 25% over 140pt of entry, starting 16pt of scroll after the face.
    /// `lead` is how far above the edge this view's top is when it starts, so the person arrives first.
    func rising(_ motion: Bool, lead: CGFloat, landed: Bool = true) -> some View {
        visualEffect { c, p in
            let e = !motion ? 1 : landed ? entered(p, lead: lead, span: 140) : 0
            return c.offset(y: (landed ? 14 : 10) * (1 - e)).opacity(landed ? 0.25 + 0.75 * e : e)
        }
    }

    /// The system spinner, only where the authored pull is off (Reduce Motion).
    @ViewBuilder func refreshable(if on: Bool, action: @escaping @MainActor @Sendable () async -> Void) -> some View {
        if on { refreshable { await action() } } else { self }
    }
}

/// The top gap a pull to refresh leaves: 72pt from release until the load resolves, whatever the scroll view does meanwhile; otherwise only what the pull itself opens.
/// `hold` is the pinned gap (72 while the load runs, easing to 0 as it closes) and `pull` how far the feed is overscrolled.
nonisolated func refreshGap(hold: CGFloat, pull: CGFloat) -> CGFloat { max(hold, pull) }

/// The refresh clock exists only while the gap does.
nonisolated func refreshClockVisible(holding: Bool, pull: CGFloat) -> Bool { holding || pull > 0 }

/// A lane time label's opacity near the scrolling clock: 0 inside the band (the dial and the date under it), back to 1 over `ramp` points outside it.
/// `amount` is how visible the clock is (0 hidden, 1 shown); at 0 the label is untouched.
nonisolated func labelOpacity(label: ClosedRange<CGFloat>, band: ClosedRange<CGFloat>, amount: CGFloat, ramp: CGFloat = 16) -> CGFloat {
    let d = max(0, band.lowerBound - label.upperBound, label.lowerBound - band.upperBound)
    return 1 - amount * (1 - min(d / ramp, 1))
}

#if DEBUG
/// Recordings only (`-debugStrip YES`): the scroll offset and the refresh's state as black and white cells along the top edge, read back from the video frame by frame.
nonisolated(unsafe) var debugOffset: CGFloat = 0
nonisolated(unsafe) var debugFlags: Int = 0

struct DebugStrip: View {
    var body: some View {
        TimelineView(.animation) { _ in
            let code = (Int((debugOffset + 512) * 8) & 0xFFFF) | (debugFlags & 0xFF) << 16
            HStack(spacing: 0) {
                ForEach(0..<24, id: \.self) { Rectangle().fill(code >> $0 & 1 == 1 ? .white : .black).frame(width: 12, height: 5) }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(maxHeight: .infinity, alignment: .top).ignoresSafeArea().allowsHitTesting(false).accessibilityHidden(true)
    }
}
#endif

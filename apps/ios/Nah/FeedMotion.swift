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

import SwiftUI

struct ClockLabel: Identifiable {
    let id: Int
    /// Vertical centre of the moment's time label, in scroll-content coordinates.
    let y: CGFloat
    let time: Date
}

/// Overlaid on the feed's lane area, not inside the scroll content. Drawn in a later stage.
struct TimelineClockLayer: View {
    let labels: [ClockLabel]
    /// Midpoint of the feed's visible area, in scroll-content coordinates.
    let middleY: CGFloat
    /// True while the scroll view is not idle.
    let scrolling: Bool

    var body: some View { EmptyView() }
}

import SwiftUI

nonisolated struct ClockLabel: Identifiable {
    let id: Int
    /// Vertical centre of the moment's time label, in scroll-content coordinates.
    let y: CGFloat
    let time: Date
}

nonisolated struct ClockReading: Equatable {
    /// The time the hands show.
    let time: Date
    /// The moment whose day the date line shows.
    let day: Date
}

/// The hands between two moments `a` (newer) and `b` (older), a fraction `f` of the way down.
nonisolated func clockStep(from a: Date, to b: Date, f: Double) -> ClockReading {
    let gap = a.timeIntervalSince(b), half = 12.0 * 3600
    if gap <= half {
        let t = a.addingTimeInterval(-f * gap)
        return ClockReading(time: t, day: t)
    }
    // Over twelve hours the hands go about once round and still land on b's time of day.
    var g = gap.truncatingRemainder(dividingBy: half)
    if g < half / 2 { g += half }
    return ClockReading(time: a.addingTimeInterval(-f * g), day: f < 0.5 ? a : b)
}

/// `labels` run top to bottom (newest first). Rows the lazy feed has not drawn are simply absent.
nonisolated func clockReading(labels: [ClockLabel], middleY: CGFloat) -> ClockReading? {
    guard let first = labels.first, let last = labels.last else { return nil }
    if middleY <= first.y { return ClockReading(time: first.time, day: first.time) }
    if middleY >= last.y { return ClockReading(time: last.time, day: last.time) }
    let i = labels.indices.dropLast().last { labels[$0].y <= middleY }!
    let (a, b) = (labels[i], labels[i + 1])
    return clockStep(from: a.time, to: b.time, f: Double((middleY - a.y) / (b.y - a.y)))
}

/// How far the second hand moves, in turns, as the middle line goes from `old` to `new`:
/// one turn per moment passed, turning the way the time does: back (negative) as the feed scrolls into the past, forward toward now.
nonisolated func secondHandAdvance(labels: [ClockLabel], from old: CGFloat, to new: CGFloat) -> Double {
    let (lo, hi) = (min(old, new), max(old, new))
    return (new > old ? -1 : 1) * zip(labels, labels.dropFirst()).reduce(0) { sum, step in
        let overlap = min(hi, step.1.y) - max(lo, step.0.y)
        return overlap > 0 ? sum + Double(overlap / (step.1.y - step.0.y)) : sum
    }
}

nonisolated func nearestLabelID(labels: [ClockLabel], middleY: CGFloat) -> Int? {
    labels.min { abs($0.y - middleY) < abs($1.y - middleY) }?.id
}

/// "Sat 13 Sep"
func clockDate(_ d: Date) -> String {
    d.formatted(Date.VerbatimFormatStyle(
        format: "\(weekday: .abbreviated) \(day: .defaultDigits) \(month: .abbreviated)",
        locale: Locale(identifier: "en_US"), timeZone: .current, calendar: .current))
}

private struct ClockFace: View {
    let time: Date
    let turn: Double
    /// How far a refresh's jump into the future has got: 1 is a day, the hour hand twice round.
    var jump = 0.0

    var body: some View {
        ZStack {
            SwiftUI.Circle().fill(.surface1).shadow(color: .clockShadow, radius: 6, x: 0, y: 4)
            Canvas { c, _ in
                c.scaleBy(x: 44 / 48, y: 44 / 48)  // drawn on the 48pt dial and scaled, so hands, ticks and strokes keep their proportions
                let mid = CGPoint(x: 24, y: 24)
                c.stroke(Path(ellipseIn: CGRect(x: 0.5, y: 0.5, width: 47, height: 47)), with: .color(.surface4), lineWidth: 1)
                func spoke(_ angle: Double, from r0: CGFloat, to r1: CGFloat) -> Path {
                    var p = Path()
                    p.move(to: CGPoint(x: mid.x + r0 * sin(angle), y: mid.y - r0 * cos(angle)))
                    p.addLine(to: CGPoint(x: mid.x + r1 * sin(angle), y: mid.y - r1 * cos(angle)))
                    return p
                }
                let round = { (w: CGFloat) in StrokeStyle(lineWidth: w, lineCap: .round) }
                for k in 0..<4 { c.stroke(spoke(Double(k) * .pi / 2, from: 19, to: 21.5), with: .color(.text4), style: round(1.5)) }
                let t = Calendar.current.dateComponents([.hour, .minute, .second], from: time)
                let h = Double((t.hour ?? 0) % 12), m = Double(t.minute ?? 0), s = Double(t.second ?? 0)
                let sec: Double = h * 3600 + m * 60 + s
                c.stroke(spoke((sec / 43200 + 2 * jump) * 2 * .pi, from: 0, to: 11), with: .color(.text1), style: round(3))
                c.stroke(spoke((sec.truncatingRemainder(dividingBy: 3600) / 3600 + 8 * jump) * 2 * .pi, from: 0, to: 16), with: .color(.text1), style: round(1.5))
                c.stroke(spoke(turn * 2 * .pi, from: -4, to: 18), with: .color(.pomegranate), style: round(1.25))
                c.fill(Path(ellipseIn: CGRect(x: 24 - 1.75, y: 24 - 1.75, width: 3.5, height: 3.5)), with: .color(.pomegranate))
            }
        }
        .frame(width: 44, height: 44)
    }
}

/// Overlaid on the feed's lane area, not inside the scroll content.
struct TimelineClockLayer: View {
    let labels: [ClockLabel]
    /// Midpoint of the feed's visible area, in scroll-content coordinates.
    let middleY: CGFloat
    /// True while the scroll view is not idle.
    let scrolling: Bool

    @Binding var shown: Bool
    @State private var secondTurn = 0.0
    @State private var lastTick = Date.distantPast
    @State private var hide: Task<Void, Never>?

    var body: some View {
        let reading = clockReading(labels: labels, middleY: middleY)
        GeometryReader { g in
            // The visible area's midpoint: the layer's own centre sits half the bottom inset too low.
            let mid = (g.size.height + g.safeAreaInsets.top - g.safeAreaInsets.bottom) / 2
            if let reading {
                ClockFace(time: reading.time, turn: secondTurn).position(x: Lane.clockX, y: mid)
                Text(clockDate(reading.day))
                    .font(.caption.weight(.medium)).foregroundStyle(.text2)
                    .lineLimit(1).minimumScaleFactor(Lane.pullDateScale)
                    .dynamicTypeSize(...DynamicTypeSize.xLarge)  // as PullClock: larger, and the date is cut off
                    .contentTransition(.opacity).animation(.easeInOut(duration: 0.15), value: clockDate(reading.day))
                    .frame(width: Lane.clockWidth)
                    .accessibilityHidden(true)  // before the position, which would stretch it over the whole feed
                    .position(x: Lane.clockX, y: mid + 22 + 4 + 8)
            }
        }
        .opacity(shown ? 1 : 0)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .onChange(of: middleY) { old, new in
            // A fling passes moments faster than the eye can follow a hand; past three turns a second it would seem to run backwards.
            let now = Date(), dt = min(now.timeIntervalSince(lastTick), 1.0 / 30)
            let step = secondHandAdvance(labels: labels, from: old, to: new)
            secondTurn += step.sign == .minus ? max(step, -3 * dt) : min(step, 3 * dt)
            lastTick = now
        }
        .onChange(of: scrolling) { _, now in
            hide?.cancel()
            if now {
                withAnimation(.easeOut(duration: 0.15)) { shown = true }
            } else {
                hide = Task {
                    try? await Task.sleep(for: .seconds(2))
                    guard !Task.isCancelled else { return }
                    withAnimation(.easeOut(duration: 0.25)) { shown = false }
                }
            }
        }
    }
}

/// The third pull within any 60 seconds, and each further one while three fall inside them, gets told to relax. `pulls` includes this one.
nonisolated func refreshIsNagging(pulls: [Date], now: Date) -> Bool {
    pulls.filter { now.timeIntervalSince($0) <= 60 }.count >= 3
}

/// The clock of a pull to refresh: it reads now, its second hand sweeping, today's date under it.
/// From `jumpStart` its hands race a day ahead, easing in and out, and the date steps to tomorrow with them.
struct PullClock: View {
    var jumpStart: Date?
    static let jumpTime = 1.2

    var body: some View {
        TimelineView(.animation) { ctx in
            let t = jumpStart.map { min(max(ctx.date.timeIntervalSince($0) / Self.jumpTime, 0), 1) } ?? 0
            let jump = t * t * (3 - 2 * t)
            let date = clockDate(ctx.date.addingTimeInterval(86_400 * jump))
            VStack(spacing: 2) {
                // Mid-jump the hands run clockwise eight times and twice; at 1 they are back on now's reading, a day on.
                ClockFace(time: ctx.date, turn: ctx.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 60) / 60, jump: jump)
                Text(date)
                    .font(.caption.weight(.medium)).foregroundStyle(.text2)
                    .lineLimit(1).minimumScaleFactor(Lane.pullDateScale)
                    .contentTransition(.opacity).animation(.easeInOut(duration: 0.15), value: date)
                    .frame(width: Lane.pullDateWidth)
                    .dynamicTypeSize(...DynamicTypeSize.xLarge)  // chrome: larger, and the date is cut to "Tue..."
            }
        }
        .accessibilityHidden(true)
    }
}

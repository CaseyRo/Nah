import SwiftUI

/// A day as the feed names it (DESIGN.md, Days): "Yesterday" with "23 Dec" beside it, heard as "Yesterday, Wednesday 23 December".
struct DayName: Equatable {
    let title: String
    var date: String? = nil
    let spoken: String
}

/// English like the rest of the app, whatever the phone's language.
func dayName(_ day: Date, now: Date, calendar: Calendar = .current) -> DayName {
    func say(_ format: Date.FormatString) -> String {
        day.formatted(Date.VerbatimFormatStyle(format: format, locale: Locale(identifier: "en_US"), timeZone: calendar.timeZone, calendar: calendar))
    }
    let ago = calendar.dateComponents([.day], from: calendar.startOfDay(for: day), to: calendar.startOfDay(for: now)).day ?? 0
    let weekday = say("\(weekday: .wide)")
    let short = say("\(day: .defaultDigits) \(month: .abbreviated)"), long = say("\(day: .defaultDigits) \(month: .wide)")
    if ago < 7 {
        let title = ago <= 0 ? "Today" : ago == 1 ? "Yesterday" : weekday  // a clock set back leaves a moment "ahead": Today
        return DayName(title: title, date: short, spoken: ago <= 1 ? "\(title), \(weekday) \(long)" : "\(weekday) \(long)")
    }
    let year = calendar.isDate(day, equalTo: now, toGranularity: .year) ? "" : " " + say("\(year: .defaultDigits)")
    let full = "\(weekday) \(long)\(year)"
    return DayName(title: full, spoken: full)
}

/// What the feed lays out: each day's name, then its moments.
struct FeedItem: Identifiable {
    /// The moment's id; a day's is negative.
    let id: Int
    /// Its midnight.
    let day: Date
    /// Nil for the day's name.
    var moment: Moment?
}

/// `moments` run newest first.
func feedItems(_ moments: [Moment], calendar: Calendar = .current) -> [FeedItem] {
    var items: [FeedItem] = []
    for moment in moments {
        let day = calendar.startOfDay(for: moment.at)
        if items.last?.day != day { items.append(FeedItem(id: -Int(day.timeIntervalSinceReferenceDate), day: day)) }
        items.append(FeedItem(id: moment.id, day: day, moment: moment))
    }
    return items
}

/// The clock's labels on the feed. A day's line is midnight: the hands reach 12 on it and the date turns there, however long the gap.
func clockLabels(_ items: [FeedItem], labelYs: [Int: CGFloat], lineYs: [Date: CGRect], calendar: Calendar = .current) -> [ClockLabel] {
    var labels: [ClockLabel] = [], newer: Date?
    for item in items {
        if let moment = item.moment {
            if let y = labelYs[moment.id] { labels.append(ClockLabel(id: moment.id, y: y, time: moment.at)) }
        } else {
            if let newer, let y = lineYs[item.day]?.minY {
                let end = calendar.date(byAdding: .day, value: 1, to: item.day)!.addingTimeInterval(-1)
                labels += [ClockLabel(id: item.id, y: y, time: newer), ClockLabel(id: item.id - 1, y: y, time: end)]
            }
            newer = item.day
        }
    }
    return labels
}

/// The line between two days and the day's name under it. It is part of the feed and does not stick.
struct DayLine: View {
    let name: DayName
    /// The first day has no line, as the header's stands above it; its place is kept, so a day that becomes first moves nothing.
    let first: Bool
    let motion: Bool
    /// The day opened with a moment just posted or pulled: its name comes with that moment's words.
    var arriving = false
    @State private var shown = false

    var body: some View {
        VStack(spacing: 0) {
            Rectangle().fill(.surface4).frame(height: 1).opacity(first ? 0 : 1)
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .firstTextBaseline, spacing: 8) { words }
                VStack(alignment: .leading, spacing: 2) { words }
            }
            .padding(.leading, Lane.content).padding(.trailing, 16).frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, 20).padding(.bottom, 24 - Lane.top)  // the first moment's name starts 24pt under the day's
        }
        .rising(motion, lead: 10)
        .opacity(arriving && motion && !shown ? 0 : 1)
        // Set for every line, so a day that already stands is not hidden when a newer moment joins it.
        .task { withAnimation(arriving && motion ? .bloom.delay(0.2) : nil) { shown = true } }
    }

    @ViewBuilder private var words: some View {
        // The name carries the whole day for VoiceOver: an element made of both has no text size of its own, which the audit flags.
        Text(name.title).font(.day).foregroundStyle(.text1).fixedSize(horizontal: false, vertical: true)
            .accessibilityLabel(name.spoken).accessibilityAddTraits(.isHeader).accessibilityIdentifier("day")
        if let date = name.date { Text(date).font(.nahCaption).foregroundStyle(.text2).accessibilityHidden(true) }
    }
}

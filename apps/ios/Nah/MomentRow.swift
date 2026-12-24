import SwiftUI

// shortcut: fixed 24-hour time, follow the locale once the lane is designed for AM/PM
func clock24(_ date: Date) -> String {
    let c = Calendar.current.dateComponents([.hour, .minute], from: date)
    return String(format: "%02d:%02d", c.hour ?? 0, c.minute ?? 0)
}

/// A text cut at six lines, with "Read on" only when the text really is cut.
private struct MomentText: View {
    let title: String?
    let text: String
    let moment: Moment
    let focus: FocusLink?
    @State private var shown: CGFloat = 0
    @State private var full: CGFloat = 0

    var body: some View {
        VStack(alignment: .leading, spacing: Lane.part) {
            if let title { Text(title).font(.momentTitle).foregroundStyle(.text1) }
            Text(text).font(.moment).lineSpacing(3).lineLimit(6)
                .onGeometryChange(for: CGFloat.self, of: { $0.size.height }, action: { shown = $0 })
                .background(alignment: .top) {
                    Text(text).font(.moment).lineSpacing(3).fixedSize(horizontal: false, vertical: true).hidden()
                        .onGeometryChange(for: CGFloat.self, of: { $0.size.height }, action: { full = $0 })
                }
            if full > shown + 1 {
                Button { focus?.open(Focus(moment: moment)) } label: {
                    Text("Read on").font(.label).foregroundStyle(.text2).padding(.top, 20).padding(.bottom, 8).contentShape(.rect)
                }
                .buttonStyle(PressStyle()).padding(.top, -20).padding(.bottom, -8).accessibilityIdentifier("readon.\(moment.id)")
            }
        }
        .focusSource(full > shown + 1 ? focus : nil, Focus(moment: moment))  // title, excerpt and "Read on" together: like the focus it grows into
    }
}

struct MomentRow: View {
    let moment: Moment
    let isMine: Bool
    var focus: FocusLink?
    /// Reduce Motion: this is the lane label nearest the feed's middle.
    var emphasis = false
    /// False under Reduce Motion: nothing here moves with the scroll.
    let motion: Bool
    /// The moment a pull to refresh brings: its face lands on the bloom spring, its words follow 120ms later.
    var arriving = false
    /// On a person's page: no name and no face (the head says who), and `dated` puts the day under the time.
    var onPage = false
    var dated = false
    /// Opens the poster's page from the name or the face; nil where there is nowhere to go.
    var openPerson: (() -> Void)?
    /// Arriving from the first run: what of this row is there yet, and where its bead is on the screen.
    var here: (face: Bool, words: Bool, rail: Bool)?
    var onBead: ((CGPoint) -> Void)?
    /// The scrolling clock's dial centre in the scroll view and how visible it is (0 or 1): the lane time labels fade out of its way.
    var clockMid: CGFloat = 0
    var clockAmount: CGFloat = 0
    @Binding var labelY: CGFloat
    @Environment(Reacting.self) private var reacting
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var faceDone = false
    @State private var wordsDone = false
    @State private var born = CACurrentMediaTime()  // the insert's own clock: .task starts some ms after it
    private var faceIn: Bool { here?.face ?? (!arriving || faceDone) }
    private var wordsIn: Bool { here?.words ?? (!arriving || wordsDone) }

    var body: some View {
        content.padding(.leading, Lane.content)
            .padding(.top, Lane.top).padding(.bottom, Lane.between - Lane.top)  // a page's date hangs into this room
            .background(alignment: .leading) {  // behind the face: a bead on a thread
                Rectangle().fill(.surface4).frame(width: 1).scaleEffect(y: here?.rail == false ? 0 : 1, anchor: .top).padding(.leading, Lane.width)
            }
            .task {
                guard arriving, motion else { return }
                // The refresh clock starts fading at this same instant; the face waits 80ms from the insert so the two never share pixels.
                let late = CACurrentMediaTime() - born
                withAnimation(Animation.bloomScale.delay(max(0, 0.08 - late))) { faceDone = true }
                withAnimation(Animation.bloom.delay(max(0, 0.2 - late))) { wordsDone = true }
            }
    }

    /// The face (or the deleted moment's bead) on the rail and the time left of it, both centred on the first line.
    private var lane: some View {
        ZStack(alignment: .leading) {
            if case .deleted = moment.body {
                SwiftUI.Circle().fill(.surface2).overlay { SwiftUI.Circle().strokeBorder(Color.surface4, lineWidth: 1.5) }
                    .frame(width: 8, height: 8).landing(motion, landed: faceIn).offset(x: Lane.rail - Lane.content - 4)
            } else if !onPage {
                Avatar(person: moment.by, size: 28, scales: false)
                    .onGeometryChange(for: CGPoint.self, of: { [wanted = onBead != nil] in wanted ? CGPoint(x: $0.frame(in: .global).midX, y: $0.frame(in: .global).midY) : .zero }, action: { onBead?($0) })
                    .padding(3).background(.surface2, in: .circle)
                    .contentShape(.interaction, SwiftUI.Circle().inset(by: -5))  // 44pt
                    .onTapGesture { openPerson?() }
                    .accessibilityHidden(true)  // the name is the way in
                    .landing(motion, landed: faceIn)
                    .offset(x: Lane.rail - Lane.content - 17)
            }
            Text(clock24(moment.at))
                .font(emphasis && onPage ? .footnote.weight(.semibold).monospacedDigit() : .nahCaption).foregroundStyle(emphasis && onPage ? .text1 : .text2)
                .lineLimit(1).minimumScaleFactor(0.6)
                .dynamicTypeSize(...DynamicTypeSize.xLarge)  // the lane is a fixed width
                .opacity(emphasis && !onPage ? 0 : 1)
                .rising(motion, lead: 8, landed: wordsIn)
                .modifier(StepAside(clockMid: clockMid, clockAmount: clockAmount))
                .frame(width: Lane.width - 22, alignment: .trailing)  // its right edge 22pt left of the rail
                .overlay(alignment: .bottom) {  // hung from a zero-height strip on the time's lower edge
                    // 4pt narrower than the lane, to stay clear of the screen's edge
                    if dated { Color.clear.frame(height: 0).overlay(alignment: .topTrailing) { day.frame(width: Lane.width - 26, alignment: .trailing) } }
                }
                .overlay(alignment: .topTrailing) {
                    if emphasis && !onPage { VStack(alignment: .trailing, spacing: 0) {  // a page keeps its own date where it stands
                        Text(clock24(moment.at)).font(.footnote.weight(.semibold).monospacedDigit()).foregroundStyle(.text1)
                        Text(clockDate(moment.at)).font(.caption.weight(.medium)).foregroundStyle(.text2)
                            .lineLimit(1).minimumScaleFactor(Lane.pullDateScale)  // one line, right-aligned to the same edge, a little smaller before it wraps
                    }
                    .dynamicTypeSize(...DynamicTypeSize.xLarge)
                    .frame(width: Lane.width - 22, alignment: .trailing)  // the lane's full width left of that edge
                    .fixedSize(horizontal: false, vertical: true).transition(.opacity) }
                }
                .animation(.easeInOut(duration: 0.15), value: emphasis)
                // One element, so the day is heard with its time and before what it dates.
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(([clock24(moment.at)] + (dated || emphasis && !onPage ? [dateLines.joined(separator: " ")] : [])).joined(separator: ", "))
                .accessibilityAddTraits(.isStaticText)
                .onGeometryChange(for: CGFloat.self, of: { $0.frame(in: .named(feedSpace)).midY }, action: { labelY = $0 })
                .offset(x: -Lane.content)
        }
    }

    /// "Mon", "21 Dec", and the year when it is another one.
    private var dateLines: [String] {
        var lines = clockDate(moment.at).split(separator: " ", maxSplits: 1).map(String.init)
        if !Calendar.current.isDate(moment.at, equalTo: .now, toGranularity: .year) { lines.append(moment.at.formatted(.dateTime.year())) }
        return lines
    }

    /// The date under the time, its footnote: no weekday, which only VoiceOver says, and the year under it when it is another one.
    private var day: some View {
        VStack(alignment: .trailing, spacing: 0) {
            ForEach(dateLines.dropFirst(), id: \.self) { Text($0) }
        }
        .font(.caption2.monospacedDigit()).foregroundStyle(.textNote)
        .lineLimit(1).padding(.top, 1)
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .modifier(StepAside(clockMid: clockMid, clockAmount: clockAmount))
        .rising(motion, lead: 8, landed: wordsIn)
        .fixedSize(horizontal: false, vertical: true)
    }

    /// An unseen stand-in for the content's first line, which the time is level with on a person's page.
    @ViewBuilder private var firstLine: some View {
        switch moment.body {
        case .text(let title, _): Text(" ").font(title == nil ? .moment : .momentTitle)
        case .spot: Text(" ").font(.momentTitle)
        case .voice, .music: Text(" ").font(.name).frame(minHeight: 40)  // the player's middle; the song's title
        default: Text(" ").font(.name)
        }
    }

    @ViewBuilder private var name: some View {
        let text = Text(moment.by.name).font(.name).foregroundStyle(.text1)
        if let openPerson {
            Button(action: openPerson) { text.frame(minWidth: 44, alignment: .leading).padding(.top, 16).padding(.bottom, 9).contentShape(.rect) }
                .buttonStyle(PressStyle()).padding(.top, -16).padding(.bottom, -9)  // 44pt without moving a line
                .accessibilityHint("Opens their page").accessibilityIdentifier("name.\(moment.id)")
        } else {
            text
        }
    }

    @ViewBuilder private var content: some View {
        if case .deleted = moment.body {
            Text("\(moment.by.name) deleted this moment.").font(.marker).foregroundStyle(.text2)
                .rising(motion, lead: 10, landed: wordsIn)
                .padding(.trailing, 16).frame(maxWidth: .infinity, alignment: .leading)
                .overlay(alignment: .leading) { lane }
        } else if onPage {
            VStack(alignment: .leading, spacing: Lane.part) {
                momentBody
                foot
            }
            .rising(motion, lead: 10, landed: wordsIn)
            .frame(maxWidth: .infinity, alignment: .leading)
            .overlay(alignment: .topLeading) { firstLine.hidden().overlay(alignment: .leading) { lane } }
        } else {
            VStack(alignment: .leading, spacing: Lane.part) {
                name
                momentBody
                foot
            }
            .rising(motion, lead: 10, landed: wordsIn)
            .frame(maxWidth: .infinity, alignment: .leading)
            // Outside the rising column, so the face is already there when the words arrive; the hidden name is the line the lane centres on.
            .overlay(alignment: .topLeading) { Text(moment.by.name).font(.name).hidden().overlay(alignment: .leading) { lane } }
        }
    }

    @ViewBuilder private var momentBody: some View {
        switch moment.body {
        case .text(let title, let text):
            MomentText(title: title, text: text, moment: moment, focus: focus).foregroundStyle(.text1).padding(.trailing, 16)
        case .photo(let image, let line):
            Button { focus?.open(Focus(moment: moment)) } label: { MomentPhoto(image: image, picture: moment.picture, motion: motion).focusSource(focus, Focus(moment: moment), radius: 0) }
                .buttonStyle(PressStyle()).accessibilityLabel("Photo by \(moment.by.name)").accessibilityIdentifier("photo.\(moment.id)")
            caption(line)
        case .voice(let seconds, let line):
            HStack(spacing: 12) {
                Button { focus?.open(Focus(moment: moment)) } label: {
                    Image(systemName: "play.fill").font(.system(size: 14)).foregroundStyle(.text1)
                        .frame(width: 40, height: 40).background(.surface3, in: .circle)
                        .focusSource(focus, Focus(moment: moment), radius: 20)
                        .padding(2).contentShape(.circle)  // 44pt tap area
                }
                .buttonStyle(PressStyle()).padding(-2).accessibilityLabel("Play").accessibilityIdentifier("play.\(moment.id)")
                Waveform(seed: moment.id)
                Text("\(seconds / 60):\(String(format: "%02d", seconds % 60))").font(.nahCaption).foregroundStyle(.text2)
            }
            .padding(.trailing, 16)
            .zIndex(1)  // without a line, "Read it" borrows room from the disc: what you see of the disc still plays
            caption(line)
            if moment.transcript != nil {
                Button { focus?.open(Focus(moment: moment, reading: true)) } label: {
                    Text("Read it").font(.label).foregroundStyle(.text2).focusSource(focus, Focus(moment: moment, reading: true))
                        .padding(.top, 20).padding(.bottom, 8).contentShape(.rect)
                }
                .buttonStyle(PressStyle()).padding(.top, -20).padding(.bottom, -8).accessibilityIdentifier("readit.\(moment.id)")
            }
        case .music(let title, let artist, let art):
            Button { focus?.open(Focus(moment: moment)) } label: {
                HStack(spacing: 12) {
                    RecordSleeve(art: art, picture: moment.picture, motion: motion).focusSource(focus, Focus(moment: moment), radius: 6)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(title).font(.name).foregroundStyle(.text1)
                        Text(artist).font(.label).foregroundStyle(.text2)
                    }
                    .multilineTextAlignment(.leading)
                    Spacer(minLength: 0)
                }
            }
            .buttonStyle(PressStyle()).padding(.trailing, 16).accessibilityIdentifier("song.\(moment.id)")
            caption(moment.line)
        case .spot(let name, let area, let with):
            SpotWords(by: moment.by, name: name, area: area, with: with)
                .lineLimit(onPage ? nil : 2).padding(.trailing, 16)
                .accessibilityIdentifier("spot.\(moment.id)")
            caption(moment.line)
        case .deleted:
            EmptyView()
        }
    }

    @ViewBuilder private func caption(_ line: String?) -> some View {
        if let line {
            Text(line).font(.bodyLine).lineSpacing(1).foregroundStyle(.text1).padding(.trailing, 16)
        }
    }

    @ViewBuilder private var foot: some View {
        if isMine {
            if moment.place != nil || !moment.reactions.isEmpty {
                VStack(alignment: .leading, spacing: Lane.part) {
                    if let place = moment.place { Text(place).font(.nahCaption).foregroundStyle(.text2) }
                    ReactorList(moment: moment)
                }
                // Ends before the + column (56pt disc and 24pt margin, with room); at accessibility sizes a name needs that room.
                .padding(.trailing, typeSize.isAccessibilitySize ? 16 : 88)
                .padding(.top, Lane.foot - Lane.part)
            }
        } else {
            HStack(spacing: 12) {
                ReactionButton(id: moment.id, motion: motion)
                if let place = moment.place {
                    Text(place).font(.nahCaption).foregroundStyle(.text2)
                        .opacity(reacting.open == moment.id ? 0 : 1)  // gone as the pill opens, back as it folds
                        .animation(motion ? .easeOut(duration: 0.1).delay(reacting.open == moment.id ? 0 : 0.25) : nil, value: reacting.open == moment.id)
                }
            }
            .padding(.trailing, 16)
            .padding(.top, Lane.foot - Lane.part)
        }
    }
}

/// "with Maya and Jonas": up to three names, then "and others", never a number. Nil with nobody.
nonisolated func withWords(_ names: [String]) -> String? {
    guard let last = names.last else { return nil }
    if names.count > 3 { return "with \(names.prefix(3).joined(separator: ", ")) and others" }
    return names.count == 1 ? "with \(last)" : "with \(names.dropLast().joined(separator: ", ")) and \(last)"
}

/// A spot's words (DESIGN.md, Moments in the feed, Spot): the pin and the name, the area, and who is there. One element for VoiceOver.
private struct SpotWords: View {
    let by: Person
    let name: String
    let area: String?
    let with: [Person]
    @Environment(\.dynamicTypeSize) private var typeSize

    private var people: String? { withWords(with.map { $0.id == 0 ? "you" : $0.name }) }  // 0 is you

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Image(systemName: "mappin.circle.fill").symbolRenderingMode(.palette).foregroundStyle(Color.onPomegranate, .pomegranate)
                .font(.system(size: 22)).frame(width: 24)
            VStack(alignment: .leading, spacing: 2) {
                Text(name).font(.momentTitle).foregroundStyle(.text1)
                if let area { Text(area).font(.label).foregroundStyle(.text2) }
                if let people {
                    let row = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4)) : AnyLayout(HStackLayout(spacing: 8))
                    row {
                        HStack(spacing: -8) { ForEach(with.prefix(3)) { Avatar(person: $0, size: 24, scales: false) } }
                            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)  // larger, an initial outgrows its face
                        Text(people).font(.label).foregroundStyle(.text2).lineLimit(nil).fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.top, 6)
                }
            }
        }
        .fixedSize(horizontal: false, vertical: true)  // at the largest sizes a page otherwise squeezes the lines away
        .accessibilityElement(children: .ignore)
        .accessibilityLabel([by.id == 0 ? "You are at \(name)" : "\(by.name) is at \(name)", area, people].compactMap { $0 }.joined(separator: ", "))
    }
}

/// From the fourth reactor on, your own moment's foot is one line (DESIGN.md, Your own moment); nil up to three.
struct ReactorLine {
    let faces: [Person], kinds: [Reaction], spoken: String

    init?(_ reactions: [(Person, Reaction)], from: Int = 4) {
        guard reactions.count >= from else { return nil }
        faces = reactions.prefix(5).map(\.0)
        kinds = Reaction.allCases.filter { kind in reactions.contains { $0.1 == kind } }
        spoken = "Reactions from " + (reactions.count > 3 ? "\(reactions.prefix(3).map(\.0.name).joined(separator: ", ")) and others"
            : reactions.map { "\($0.0.name), \($0.1.label.lowercased())" }.joined(separator: ", "))
    }
}

/// Who reacted to your own moment: up to three a face, the reaction and a name each; more are one line that opens everyone.
struct ReactorList: View {
    let moment: Moment
    /// What the line lies on, for the ring around each face.
    var ground: Color = .surface2
    /// In a song's focus: the line in a pill of this width, from the first reaction.
    var pill: CGFloat?
    @State private var everyone = false
    @ScaledMetric(relativeTo: .body) private var typeScale: CGFloat = 1
    @Environment(Reacting.self) private var reacting

    var body: some View {
        if let line = ReactorLine(moment.reactions, from: pill == nil ? 4 : 1) {
            let open = Button {
                reacting.open = nil  // an open reaction row folds first
                everyone = true
            } label: {
                // As large as the text asks for, or as one line allows; a pill too narrow for all the faces shows fewer.
                ViewThatFits(in: .horizontal) {
                    // One flat list: ViewThatFits traps on a ForEach inside a ForEach.
                    let scales = Array(stride(from: typeScale, through: min(typeScale, 0.8), by: -0.05))
                    let options = stride(from: line.faces.count, through: pill == nil ? line.faces.count : 1, by: -1).flatMap { n in scales.map { (faces: n, scale: $0) } }
                    ForEach(options.indices, id: \.self) { row(line, faces: options[$0].faces, scale: options[$0].scale) }
                }
                .padding(.vertical, pill == nil ? 13 : 0).contentShape(.rect)
            }
            Group {
                if let pill { open.buttonStyle(PillStyle(width: pill)) } else { open.buttonStyle(PressStyle()).padding(.vertical, -13) }  // 44pt without moving a line
            }
            .accessibilityLabel(line.spoken).accessibilityHint("Shows everyone").accessibilityIdentifier("reactors.\(moment.id)")
            .sheet(isPresented: $everyone) { Everyone(reactions: moment.reactions) { everyone = false } }
        } else if !moment.reactions.isEmpty {
            FlowLayout(spacing: 16) {
                ForEach(moment.reactions.indices, id: \.self) { i in
                    let (person, reaction) = moment.reactions[i]
                    HStack(spacing: 6) {
                        Avatar(person: person, size: 24)
                        ReactionFace(reaction: reaction)
                        Text(person.name).font(.nahCaption).foregroundStyle(.text2)
                    }
                    .accessibilityElement(children: .ignore).accessibilityLabel("\(person.name), \(reaction.label)")
                }
            }
        }
    }

    private func row(_ line: ReactorLine, faces: Int, scale: CGFloat) -> some View {
        HStack(spacing: pill == nil ? 12 : 8) {
            HStack(spacing: -8 * scale) {
                ForEach(line.faces.prefix(faces)) { person in
                    Avatar(person: person, size: 24 * scale, scales: false).overlay { SwiftUI.Circle().stroke(ground, lineWidth: 1.5) }
                }
            }
            HStack(spacing: 1) {  // any wider and five faces with five kinds no longer fit at full size
                ForEach(line.kinds, id: \.self) { ReactionFace(reaction: $0).scaleEffect(scale).frame(width: 22 * scale, height: 22 * scale) }
            }
        }
        .dynamicTypeSize(...DynamicTypeSize.xLarge)  // an initial stays inside its face
    }
}

/// Everyone who reacted, in the order they did. Nothing counts them, and a row does nothing.
private struct Everyone: View {
    let reactions: [(Person, Reaction)]
    let close: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            SheetHeader(title: "Reactions", titleID: "reactors.title", closeID: "reactors.close", close: close).padding(.top, 16)
            ScrollView {
                VStack(spacing: 0) {
                    ForEach(reactions.indices, id: \.self) { i in
                        let (person, reaction) = reactions[i]
                        HStack(spacing: 12) {
                            Avatar(person: person, size: 40).dynamicTypeSize(...DynamicTypeSize.xxxLarge)  // larger, the face leaves the name no room
                            Text(person.name).font(.name).foregroundStyle(.text1)
                            Spacer(minLength: 0)
                            ReactionFace(reaction: reaction)
                        }
                        .padding(.horizontal, 20).padding(.vertical, 6).frame(minHeight: 60)
                        .accessibilityElement(children: .ignore).accessibilityLabel("\(person.name), \(reaction.label.lowercased())")
                    }
                }
            }
        }
        .accessibilityAction(.escape, close)
        .presentationDetents([.medium, .large])
        .presentationCornerRadius(12)
        .presentationDragIndicator(.visible)
        .presentationBackground(.surface1)
    }
}

/// Fades a lane label out of the scrolling clock's way: its dial and the date under it.
private struct StepAside: ViewModifier {
    let clockMid: CGFloat, clockAmount: CGFloat

    func body(content: Content) -> some View {
        content.visualEffect { [clockMid, clockAmount] c, p in
            let y = p.frame(in: .scrollView).midY, h = p.size.height / 2
            return c.opacity(labelOpacity(label: y - h...y + h, band: clockMid - 22...clockMid + 22 + 4 + 16, amount: clockAmount))
        }
    }
}

import SwiftUI

nonisolated let feedSpace = "feed"

/// The logo as two single-colour vectors: the body in Text 1, the dot in Pomegranate. The wordmark's 24pt cap height is 20pt of this viewBox.
struct Wordmark: View {
    @ScaledMetric(relativeTo: .title2) private var height = 20

    /// Grows the drawing itself, not a scaled picture of it, so it stays sharp.
    var zoom: CGFloat = 1

    var body: some View {
        ZStack {
            Image("wordmark-body").resizable().scaledToFit().foregroundStyle(.text1)
            Image("wordmark-dot").resizable().scaledToFit().foregroundStyle(.pomegranate).accessibilityHidden(true)
        }
        .frame(height: height * zoom).accessibilityElement(children: .ignore).accessibilityLabel("Nah?").accessibilityAddTraits(.isImage)
    }
}

/// Where the feed's header, names and faces lead.
enum Route: Hashable { case person(Person), circle }

/// Where the scroll is, for the timeline clock alone: it changes every frame, and the rows of a long feed must not be made again with it.
@Observable private final class Scrolled {
    var middleY: CGFloat = 0
    var moving = false
}

/// Reduce Motion: whether a moment's time stands out. A flag each, so a change makes two rows again, not the whole feed.
@Observable private final class Emphasis { var on = false }

private final class Emphases {
    var id: Int?
    private var flags: [Int: Emphasis] = [:]
    subscript(id: Int) -> Emphasis {
        if let flag = flags[id] { return flag }
        let flag = Emphasis()
        flags[id] = flag
        return flag
    }
}

/// Re-runs only itself when what it reads changes.
private struct Watching<Content: View>: View {
    @ViewBuilder let content: () -> Content
    var body: some View { content() }
}

struct FeedView: View {
    /// State, as ending a connection takes someone out of it.
    @State var circle: Circle
    /// Your profile, if one was ever kept.
    @State private var you: Profile?
    /// Edit your page is up.
    @State private var editing = false
    /// The first run, lying over the feed until you have arrived.
    @State private var firstRun: Profile?
    /// Arriving: what of the feed is there. Nil once everything is.
    @State private var arrival: Arrival?
    /// Your face on its way from the photo screen to its bead: who, where and how large.
    @State private var flight: (person: Person, at: CGPoint, size: CGFloat)?
    @State private var bead = CGPoint.zero
    /// The questions behind the travelling face have gone.
    @State private var faded = false
    @State private var landings = 0
    @AppStorage("leftHand") private var leftHand = false
    @State private var plusOpen = false
    @State private var splash: Bool
    /// Where the screen's middle and the header's wordmark are, for the opening screen's glide.
    @State private var screenMid: CGFloat = 0
    @State private var wordMid: CGFloat = 0
    /// The row VoiceOver is put on, by moment id.
    @AccessibilityFocusState private var focused: Int?
    /// The person whose connection just ended, until their page has left.
    @State private var leaving: Person?
    /// Reduce Motion: the feed fades back in without them.
    @State private var feedShown = true
    @Namespace private var zoom
    /// The page's rows are their own zoom sources: the feed behind it has the same moments.
    @Namespace private var pageZoom
    @State private var path: [Route] = []
    @State private var circleSize = CirclePage.startSize
    /// The circle changed size: the feed starts at the top when it is seen again.
    @State private var resized = false
    @State private var focus: Focus?
    @State private var reacting = Reacting()
    @State private var labelYs: [Int: CGFloat] = [:]
    /// Where each day's line and name stand, by its midnight.
    @State private var dayFrames: [Date: CGRect] = [:]
    /// What the days are named against.
    @State private var now = Date.now
    @Environment(\.scenePhase) private var scenePhase
    @State private var scrolled = Scrolled()
    /// Reduce Motion: the moment whose time stands out, the one nearest the middle.
    @State private var emphases = Emphases()
    /// How far the feed is pulled down past its top.
    @State private var pull: CGFloat = 0
    /// The gap the pull's mocked load holds open, and the clock that sits in it.
    @State private var hold: CGFloat = 0
    /// From release until the load resolves; the refresh clock and the gap both hang on this and the pull, never on the scroll physics.
    @State private var holding = false
    /// The running hold, so a scroll can end it early.
    @State private var refreshing: Task<Void, Never>?
    @State private var jumpStart: Date?
    /// The one line a pull that brings nothing says, and its height, which the gap grows with.
    @State private var line: String?
    @State private var lineHeight: CGFloat = 0
    /// When the last minute's pulls were.
    @State private var pulls: [Date] = []
    /// Where the scrolling clock's dial sits in the scroll view, and whether it is on show (labels near it step aside).
    @State private var clockMid: CGFloat = 0
    @State private var clockShown = false
    @State private var fading = false
    /// The pull has brought its one moment.
    @State private var arrived = false
    /// What was posted here and what the pull brought, newest first, above the mocked feed.
    @State private var added: [Moment] = []
    /// Reduce Motion: the load resolved; the moment is inserted once the spinner has retracted (the pull is back at 0).
    @State private var arrivalPending = false
    @State private var pendingLine: String?
    @State private var arrivedShown = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var position = ScrollPosition()
    #if DEBUG
    private let demoReduce = UserDefaults.standard.bool(forKey: "reduceMotionDemo")
    #else
    private let demoReduce = false
    #endif
    private enum Arrival: Comparable { case covered, flying, landed, worded }

    init(circle: Circle, you: Profile? = nil, firstRun: Profile? = nil) {
        _circle = State(initialValue: circle)
        _you = State(initialValue: you)
        _firstRun = State(initialValue: firstRun)
        _arrival = State(initialValue: firstRun == nil ? nil : .covered)
        _splash = State(initialValue: !Splash.skipped && firstRun == nil)  // the first run is there in its place
    }

    private static let nothingNew = "Tomorrow isn't here yet."
    private static let relax = "Hey, relax. There's nothing new here to find."
    /// The held gap, tall enough for the line at any text size.
    private var gap: CGFloat { hold > 0 && line != nil ? max(hold, lineHeight + 28) : hold }
    private var reduced: Bool { reduceMotion || demoReduce }
    private let pullAt: CGFloat = 72
    /// The pull still has its moment to bring.
    private var waiting: Bool { !arrived && circle.arriving != nil }
    private var pulling: Bool { refreshClockVisible(holding: holding, pull: pull) }
    private var items: [FeedItem] { feedItems(added + circle.moments) }

    private var home: some View {
        ZStack {
            Color.surface2
                .onGeometryChange(for: CGFloat.self, of: { $0.frame(in: .global).midY }, action: { screenMid = $0 })  // inside ignoresSafeArea: the whole screen's middle
                .ignoresSafeArea()
            VStack(spacing: 0) {
                header.zIndex(1)  // the gliding wordmark passes over the feed
                    .opacity(arrival == nil ? 1 : 0)
                Rectangle().fill(.surface4).frame(height: 1).opacity(splash || arrival != nil ? 0 : 1)
                feed.overlay(alignment: .leading) {
                    if !reduced && !plusOpen {
                        let days = items  // split here, not on every frame of the scroll
                        Watching { TimelineClockLayer(labels: clockLabels(days, labelYs: labelYs, lineYs: dayFrames), middleY: scrolled.middleY, scrolling: scrolled.moving && !pulling, shown: $clockShown) }.frame(width: Lane.width)
                            .opacity(pulling ? 0 : 1)  // the pull has its own clock
                    }
                }
                .overlay(alignment: .topLeading) {
                    if !reduced && pulling {
                        PullClock(jumpStart: jumpStart).frame(width: Lane.clockWidth)  // centred on x 30, as the scrolling clock is
                            .offset(x: Lane.clockX - Lane.clockWidth / 2, y: min(refreshGap(hold: hold, pull: pull), pullAt) - 66)  // rides the top of the gap, its date 4pt above the first moment
                            .opacity(fading ? 0 : holding ? 1 : min(pull / pullAt, 1))
                    }
                }
                .overlay(alignment: .topLeading) {
                    if !reduced, let line {
                        refreshLine(line).frame(minHeight: 44).offset(y: 8)  // beside the dial
                            .opacity(fading ? 0 : 1).transition(.opacity)
                    }
                }
                .clipped()
                .opacity(splash ? 0 : 1)
            }
            .blur(radius: plusOpen ? 12 : 0)
            // No accessibilityHidden on an ancestor of the feed: while false it un-hides what is hidden inside. What lies on top is modal instead.
            .animation(reduced ? nil : .easeOut(duration: plusOpen ? 0.3 : 0.25), value: plusOpen)
            .onChange(of: plusOpen) { reacting.open = nil }
            PlusMenu(isOpen: $plusOpen, leftHand: leftHand, me: circle.me, people: circle.members(circleSize), onPost: post)
                .opacity(splash || arrival != nil ? 0 : 1)
        }
    }

    var body: some View {
        ZStack {
            NavigationStack(path: $path) {
                home
                    .toolbar(.hidden, for: .navigationBar)
                    .background(EdgeSwipeBack())
                    .navigationDestination(for: Route.self, destination: destination)
            }
            .fullScreenCover(isPresented: $editing) {
                EditPage(profile: you ?? Profile(circle.me), done: save, close: { editing = false }, again: runAgain)
            }
            if let profile = firstRun {
                // Someone with a profile has arrived before: this is the run from Edit, which can be left.
                FirstRun(profile: profile, travelling: flight != nil, arrive: arrive, close: leaveRun)
                    .opacity(faded ? 0 : 1)  // the question fades while the face is on its way
                    .allowsHitTesting(flight == nil)
                    .transition(.opacity).zIndex(20)
            }
            if let flight {
                Face(person: flight.person, size: flight.size)
                    .position(flight.at).ignoresSafeArea().allowsHitTesting(false).accessibilityHidden(true).zIndex(21)
            }
            if splash { Splash(reduced: reduced, done: enter).transition(.opacity).zIndex(20) }
            if reduced, let focus {  // Reduce Motion: a 250ms crossfade in place, not the system's zoom
                FocusView(focus: focus, onClose: { withAnimation(.easeInOut(duration: 0.25)) { self.focus = nil } }, isMine: focus.moment.by == circle.me)
                    .accessibilityElement(children: .contain).accessibilityAddTraits(.isModal)
                    .transition(.opacity).zIndex(10)
            }
            #if DEBUG
            if UserDefaults.standard.bool(forKey: "debugStrip") { DebugStrip() }
            #endif
        }
        .environment(reacting)
        .environment(\.reducedMotion, reduced)
        .sensoryFeedback(.impact(flexibility: .soft), trigger: landings)
        .onChange(of: reduced) { emphasise() }  // switched while the app is open
        // Midnight with the app open, and coming back to it on another day: the days are named again.
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)) { _ in now = .now }
        .onChange(of: scenePhase) { now = .now }
        .onChange(of: path) {
            (reacting.open, reacting.paged) = (nil, !path.isEmpty)
            if path.isEmpty, resized { resized = false; position.scrollTo(edge: .top) }  // asked while the circle covers it, it does not hold under Reduce Motion
        }
        .onChange(of: circleSize) {  // the feed follows the circle, behind it, and is read from the top again
            circle = circle.sized(circleSize)
            resized = true
        }
        #if DEBUG
        .task {  // `-demoEdit YES`: your page with Edit open, for stills
            guard UserDefaults.standard.bool(forKey: "demoEdit") else { return }
            openPage(circle.me)
            try? await Task.sleep(for: .seconds(1))
            editing = true
        }
        .task {  // `-demoPerson 1`: open that person's page, for stills
            if UserDefaults.standard.object(forKey: "demoPerson") != nil, let p = circle.people.first(where: { $0.id == UserDefaults.standard.integer(forKey: "demoPerson") }) { openPage(p) }
        }
        .task { if UserDefaults.standard.bool(forKey: "openCircle") { openCircle() } }  // for stills
        .task { await AXDump.run() }
        #endif
        .fullScreenCover(item: Binding(get: { reduced ? nil : focus }, set: { focus = $0 })) { f in
            FocusView(focus: f, isMine: f.moment.by == circle.me).navigationTransition(.zoom(sourceID: f, in: path.isEmpty ? zoom : pageZoom))
                .environment(reacting).environment(\.reducedMotion, reduced)  // a cover does not inherit the feed's environment
        }
    }

    /// The opening screen gives way: the wordmark glides home on the settle spring as the feed fades in; Reduce Motion crossfades.
    private func enter() {
        guard splash else { return }
        withAnimation(reduced ? .easeInOut(duration: 0.5) : .settle) { splash = false }
        Task {
            try? await Task.sleep(for: .milliseconds(600))
            focused = circle.moments.first?.id
        }
    }

    /// Edit's "Done": you are changed everywhere you occur, and nothing else moves.
    private func save(_ profile: Profile) {
        ProfileStore().replace(with: profile)
        you = profile
        let next = circle.with(profile)
        (circle, added) = (next, added.map(next.yours))
        editing = false
    }

    // shortcut: goes with the prototype, as "See the first run again" does.
    private func runAgain() {
        let now = you ?? Profile(circle.me), store = ProfileStore()
        if you == nil { store.replace(with: now) }  // there to come back to after a restart
        store.again.save(now.again)
        store.again.savePictures(now.again)
        withTransaction(Transaction(animation: nil)) {
            (you, firstRun, arrival, faded, path) = (now, now.again, .covered, false, [])
        }
        editing = false
    }

    private func closeRun() {
        try? FileManager.default.removeItem(at: ProfileStore().again.folder)
        withAnimation(.easeOut(duration: 0.25)) { (firstRun, arrival) = (nil, nil) }
    }

    private var leaveRun: (() -> Void)? {
        if you == nil { return nil }
        return { closeRun() }
    }

    @ViewBuilder private func destination(_ route: Route) -> some View {
        switch route {
        case .person(let pushed): page(pushed.id == circle.me.id ? circle.me : pushed)  // yours may have been edited since the push
        case .circle: CirclePage(circle: circle, size: $circleSize, open: openPage)
        }
    }

    private func page(_ p: Person) -> some View {
        let mine = p == circle.me
        let end: (() -> Void)? = mine ? nil : { leaving = p; path.removeLast() }
        let edit: (() -> Void)? = mine ? { reacting.open = nil; editing = true } : nil
        return PersonPage(person: p, moments: circle.moments(of: p, added: added), isMine: mine,
                          focus: FocusLink(space: pageZoom, open: open), end: end, edit: edit)
            .onDisappear { if leaving == p { self.end(p) } }  // the page has gone, so the rows are seen to close up
    }

    /// The first run is over: `from` is where your face stands on the photo screen.
    private func arrive(_ profile: Profile, from: CGRect) {
        var next = circle.with(profile, arriving: true)
        #if DEBUG
        if UserDefaults.standard.bool(forKey: "demoQuiet") { next = next.quiet(inviter: "Maya") }
        #endif
        you = profile
        added.removeAll { $0.by.id == next.me.id }  // as on a first arrival
        withTransaction(Transaction(animation: nil)) {
            circle = next
            position.scrollTo(edge: .top)  // run again from a feed scrolled down, the face lands there
        }
        if reduced {
            landings += 1
            withAnimation(.easeInOut(duration: 0.5)) { (firstRun, arrival) = (nil, nil) }
            focusFirst(after: 600)
            return
        }
        // The face takes its own place in one frame, unanimated: faded in, it would blink.
        withTransaction(Transaction(animation: nil)) { flight = (next.me, CGPoint(x: from.midX, y: from.midY), from.width) }
        withAnimation(.easeOut(duration: 0.25)) { faded = true }
        Task {
            func wait(_ ms: Int) async { try? await Task.sleep(for: .milliseconds(ms)) }
            await wait(80)  // the row underneath has been laid out and says where its bead is
            withAnimation(.bloomScale) { flight?.size = 28; arrival = .flying }  // the rail draws itself
            withAnimation(.bloom) { flight?.at = bead }
            await wait(450)
            landings += 1
            await wait(250)  // the spring has come to rest: the row's own face takes over
            withTransaction(Transaction(animation: nil)) { (arrival, flight, firstRun) = (.landed, nil, nil) }
            await wait(120)
            withAnimation(.bloom) { arrival = .worded }
            await wait(300)
            withAnimation(.easeOut(duration: 0.4)) { arrival = nil }
            focusFirst(after: 450)
        }
    }

    private func focusFirst(after ms: Int) {
        Task {
            try? await Task.sleep(for: .milliseconds(ms))
            focused = circle.moments.first?.id
        }
    }

    private func openPage(_ person: Person) {
        reacting.open = nil
        if case .person = path.last { return }  // a second tap during the push adds nothing
        if person == leaving || !circle.has(person) { return }  // a tap on a row still fading out
        path.append(.person(person))
    }

    private func openCircle() {
        reacting.open = nil
        if path.isEmpty { path = [.circle] }
    }

    /// Takes them out of everything. What is on screen stays where it was: first their rows wholly above it go, unseen,
    /// and the scroll gives up their height without animation, as an animated scroll does not keep step with the layout.
    private func end(_ person: Person) {
        let rows = added + circle.moments
        let offset = scrolled.middleY - clockMid
        let tops = rows.map { (labelYs[$0.id] ?? 0) - Lane.top - 11 }  // a row's top is this far above its time's middle
        let days = rows.map { Calendar.current.startOfDay(for: $0.at) }
        let head = { (i: Int) in i == 0 || days[i] != days[i - 1] ? dayFrames[days[i]]?.height ?? 0 : 0 }  // a day's name above row i
        let above = rows.indices.dropLast().filter { rows[$0].by == person && tops[$0 + 1] - head($0 + 1) <= offset }
        // A day that empties up there takes its name along.
        let emptied = Set(days).subtracting(rows.indices.filter { !above.contains($0) }.map { days[$0] })
        let height = above.reduce(0) { $0 + tops[$1 + 1] - head($1 + 1) - tops[$1] } + emptied.reduce(0) { $0 + (dayFrames[$1]?.height ?? 0) }
        let ids = Set(above.map { rows[$0].id })
        let landing = rows.indices.first { rows[$0].by != person && tops[$0] >= offset }.map { rows[$0].id }
        withTransaction(Transaction(animation: nil)) {
            circle.moments.removeAll { ids.contains($0.id) }
            added.removeAll { ids.contains($0.id) }
            if height > 0 { position.scrollTo(y: max(0, offset - height)) }
        }
        Task {
            try? await Task.sleep(for: .milliseconds(50))  // the unseen step is on screen before the seen one starts
            leaving = nil
            reacting.open = nil
            if reduced { feedShown = false }
            withAnimation(reduced ? nil : .settle) {
                circle = circle.without(person)
                added = added.without(person)
            }
            if reduced { withAnimation(.easeOut(duration: 0.25)) { feedShown = true } }
            if path.isEmpty { focused = landing ?? circle.moments.last?.id }  // back on the circle, VoiceOver stays there
            var done = AttributedString("Connection ended.")
            done.accessibilitySpeechAnnouncementPriority = .high  // not to be cut off by the row VoiceOver lands on
            AccessibilityNotification.Announcement(done).post()
        }
    }

    private func open(_ f: Focus) {
        if f.moment.by == leaving || !circle.has(f.moment.by) { return }
        reacting.open = nil  // an open reaction row folds first
        if reduced { withAnimation(.easeInOut(duration: 0.25)) { focus = f } } else { focus = f }
    }

    private var header: some View {
        ZStack {
            HStack {
                Button(action: openCircle) {
                    HStack(spacing: -8) {
                        ForEach(circle.people.dropFirst().prefix(3)) { p in
                            Avatar(person: p, size: 24).overlay { SwiftUI.Circle().stroke(Color.surface2, lineWidth: 1.5) }
                        }
                    }
                    .padding(.vertical, 10).contentShape(.rect)  // 44pt
                }
                .buttonStyle(PressStyle()).padding(.vertical, -10).accessibilityLabel("Your circle").accessibilityIdentifier("header.circle")
                Spacer()
                Button { openPage(circle.me) } label: {
                    Avatar(person: circle.me, size: 32).padding(6).contentShape(.rect)  // 44pt
                }
                .buttonStyle(PressStyle()).padding(-6).accessibilityLabel("You").accessibilityIdentifier("header.you")
            }
            .opacity(splash ? 0 : 1)
            Wordmark().hidden()  // the header keeps the small one's size
                // The opening screen is modal and names itself; under Reduce Motion it draws its own.
                .overlay { if !(splash && reduced) { Wordmark(zoom: splash ? Splash.scale : 1).frame(width: 400).accessibilityHidden(splash) } }
                .offset(y: splash && !reduced ? screenMid - wordMid : 0)
        }
        .padding(.horizontal, 16).padding(.vertical, 14)
        // The header's middle is the wordmark's. Measured here: the wordmark's own frame moves with its offset, which would feed back.
        .onGeometryChange(for: CGFloat.self, of: { $0.frame(in: .global).midY }, action: { wordMid = $0 })
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)  // chrome: the wordmark and faces must not meet
    }

    private var feed: some View {
        let held = gap
        return ScrollView {
            VStack(spacing: 0) {
                if reduced, let line {
                    refreshLine(line).padding(.top, 12).transition(.opacity)
                }
                VStack(spacing: 0) {
                    let feed = items, new = Set(added.map(\.id))
                    ForEach(feed) { item in
                        if let m = item.moment {
                            let isNew = new.contains(m.id)
                            row(m, arriving: isNew).compositingGroup()  // fades as one picture, or the folded reactions show through their disc
                                .opacity(arrival != nil && m.id != Moment.firstID || m.id == circle.arriving?.id && !arrivedShown ? 0 : 1)
                                .transition(!isNew ? .opacity : reduced ? .opacity.animation(.easeOut(duration: 0.25)) : .identity)
                        } else {
                            day(item, in: feed, new: new)
                        }
                    }
                    Group {
                        if let inviter = circle.quietInviter {
                            Text("\(inviter) invited you. It's quiet here for now.").font(.marker).foregroundStyle(.text2)
                                .fixedSize(horizontal: false, vertical: true).padding(.trailing, 16)
                        } else {
                            VStack(alignment: .leading, spacing: 12) {
                                EndOfFeedSprig(still: reduced)
                                Text("You're all caught up.").font(.marker).foregroundStyle(.text2)
                            }
                        }
                    }
                    .padding(.leading, Lane.content).padding(.top, 8).frame(maxWidth: .infinity, alignment: .leading)
                    .opacity(arrival == nil ? 1 : 0)
                }
                .scrollTargetLayout()
            }
            .visualEffect { c, p in  // the held gap, arrived moment and all: what the native pull leaves of 72pt is filled in, without a jump on release
                let top = max(0, p.frame(in: .scrollView).minY)
                return c.offset(y: refreshGap(hold: held, pull: top) - top)
            }
            .coordinateSpace(.named(feedSpace))
            .padding(.bottom, 104)  // clears the 56pt + 24pt above the safe area, with room
            .opacity(feedShown ? 1 : 0)
        }
        .scrollDisabled(plusOpen)
        .simultaneousGesture(SpatialTapGesture(coordinateSpace: .global).onEnded {  // a tap anywhere else folds the open row
            if reacting.open != nil, reacting.outside($0.location) { reacting.open = nil }
        })
        .onScrollGeometryChange(for: CGFloat.self, of: {
            $0.contentOffset.y + ($0.containerSize.height + $0.contentInsets.top - $0.contentInsets.bottom) / 2
        }, action: { scrolled.middleY = $1; emphasise() })
        .onScrollGeometryChange(for: CGFloat.self, of: { ($0.containerSize.height + $0.contentInsets.top - $0.contentInsets.bottom) / 2 }, action: { clockMid = $1 })
        .onScrollGeometryChange(for: CGFloat.self, of: { max(0, -($0.contentOffset.y + $0.contentInsets.top)) }, action: { pull = $1 })
        // Scrolled up while the gap is held: the person has moved on, so the hold ends at once.
        .onScrollGeometryChange(for: Bool.self, of: { $0.contentOffset.y + $0.contentInsets.top > 8 }, action: { _, up in
            if up, scrolled.moving, holding { endHold() }
        })
        #if DEBUG
        .onScrollGeometryChange(for: CGFloat.self, of: { $0.contentOffset.y + $0.contentInsets.top }, action: { debugOffset = $1; debugFlag(4, $1 < -72) })
        #endif
        .onScrollPhaseChange { old, phase in
            scrolled.moving = phase.isScrolling
            if phase.isScrolling { reacting.open = nil }
            if !reduced, old == .interacting, phase != .interacting, pull >= pullAt, !holding { refreshing = Task { await refresh() } }
        }
        .sensoryFeedback(.impact(weight: .light), trigger: pull >= pullAt) { _, past in past && !reduced }
        .refreshable(if: reduced) { await refreshReduced() }
        .onChange(of: pull) { _, now in
            if reduced, now == 0, let text = pendingLine { pendingLine = nil; refreshing = Task { await showReduced(text) } }
            // The spinner is gone: the rows below take their final place in one frame, and only the new row fades in.
            guard arrivalPending, now == 0 else { return }
            arrivalPending = false
            withTransaction(Transaction(animation: nil)) { arrivedShown = false; bringArriving() }
            withAnimation(.easeOut(duration: 0.25)) { arrivedShown = true }
        }
        .scrollPosition($position)
        #if DEBUG
        .task {  // `-demoFocus 8`: open that moment in focus, for stills
            let id = UserDefaults.standard.integer(forKey: "demoFocus")
            if id > 0, let m = circle.moments.first(where: { $0.id == id }) { try? await Task.sleep(for: .seconds(1)); open(Focus(moment: m)) }
        }
        .task {  // `-demoScrollTo 10`: jump to that moment's id, for stills
            let id = UserDefaults.standard.integer(forKey: "demoScrollTo")
            if id > 0 { try? await Task.sleep(for: .seconds(1)); position.scrollTo(id: id, anchor: .center) }
        }
        .task {
            guard UserDefaults.standard.bool(forKey: "demoScroll") else { return }
            try? await Task.sleep(for: .seconds(2))
            withAnimation(.linear(duration: 24)) { position.scrollTo(edge: .bottom) }
            try? await Task.sleep(for: .seconds(25))
            withAnimation(.linear(duration: 12)) { position.scrollTo(edge: .top) }
        }
        #endif
    }

    private func row(_ m: Moment, arriving: Bool = false) -> some View {
        let emphasis = emphases[m.id]
        let first = m.id == Moment.firstID ? arrival : nil
        return Watching {
            MomentRow(moment: m, isMine: m.by == circle.me, focus: FocusLink(space: zoom, open: open), emphasis: emphasis.on, motion: !reduced, arriving: arriving, openPerson: { openPage(m.by) },
                      here: first.map { ($0 >= .landed, $0 >= .worded, $0 >= .flying) },
                      onBead: m.id == Moment.firstID ? { bead = $0 } : nil,
                      clockMid: clockMid, clockAmount: clockShown && !pulling && !reduced ? 1 : 0,
                      labelY: Binding(get: { labelYs[m.id] ?? 0 }, set: { labelYs[m.id] = $0; emphasise() }))
        }
        .accessibilityFocused($focused, equals: m.id)
    }

    /// `feed` is what is laid out, `new` what was posted or pulled.
    private func day(_ item: FeedItem, in feed: [FeedItem], new: Set<Int>) -> some View {
        // The day's newest moment, which the name arrives with.
        let ids = feed.filter { $0.day == item.day }.compactMap(\.moment?.id), top = ids.first ?? 0
        return DayLine(name: dayName(item.day, now: now), first: item.id == feed.first?.id, motion: !reduced, arriving: new.contains(top))
            .onGeometryChange(for: CGRect.self, of: { $0.frame(in: .named(feedSpace)) }, action: { dayFrames[item.day] = $0 })
            .opacity(arrival != nil || ids == [circle.arriving?.id] && !arrivedShown ? 0 : 1)  // a day that already stands stays
    }

    private func emphasise() {
        let id = reduced ? nearestLabelID(labels: (added + circle.moments).compactMap { m in labelYs[m.id].map { ClockLabel(id: m.id, y: $0, time: m.at) } }, middleY: scrolled.middleY) : nil
        guard id != emphases.id else { return }
        if let old = emphases.id { emphases[old].on = false }
        if let id { emphases[id].on = true }
        emphases.id = id
    }

    /// The sheet has left: the moment lands at the top on the arrival motion, or crossfades in place under Reduce Motion.
    private func post(_ m: Moment) {
        position.scrollTo(edge: .top)
        if reduced { withTransaction(Transaction(animation: nil)) { added.insert(m, at: 0) } }
        else { withAnimation(.settle) { added.insert(m, at: 0) } }
    }

    /// The moment the pull brings, timed at the pull and above everything already there.
    private func bringArriving() {
        guard var m = circle.arriving else { return }
        m.at = .now
        arrived = true
        added.insert(m, at: 0)
    }

    private func refreshLine(_ text: String) -> some View {
        Text(text).font(.marker).foregroundStyle(.text2)
            .fixedSize(horizontal: false, vertical: true)
            .onGeometryChange(for: CGFloat.self, of: { $0.size.height }, action: { h in withAnimation(.settle) { lineHeight = h } })
            .padding(.leading, Lane.content).padding(.trailing, 16).frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityIdentifier("refresh.line")
    }

    /// Long enough to read. DEBUG `-lineSeconds 6` holds it for a UI test that only gets to look once the app is idle.
    private func lineTime(_ text: String) -> Double {
        #if DEBUG
        let held = UserDefaults.standard.double(forKey: "lineSeconds")
        if held > 0 { return held }
        #endif
        return text == Self.relax ? 2.2 : 1.6
    }

    private func say(_ text: String) {
        withAnimation(.easeOut(duration: 0.25)) { line = text }
        AccessibilityNotification.Announcement(text).post()
    }

    /// Counts this pull and says whether it is one too many.
    private func countPull() -> Bool {
        let now = Date.now
        pulls = pulls.filter { now.timeIntervalSince($0) <= 60 } + [now]
        return refreshIsNagging(pulls: pulls, now: now)
    }

    private func refreshReduced() async {
        let nag = countPull() && !waiting  // a moment still waiting comes first
        refreshing?.cancel()
        withAnimation(.easeOut(duration: 0.25)) { line = nil }
        // SwiftUI cancels a refresh task whenever the view updates, and a cancelled sleep returns at once.
        await Task { try? await Task.sleep(for: .milliseconds(1200)) }.value
        // Both wait for the spinner to have retracted.
        if !nag && waiting { arrivalPending = true } else { pendingLine = nag ? Self.relax : Self.nothingNew }
    }

    private func showReduced(_ text: String) async {
        say(text)
        try? await Task.sleep(for: .seconds(lineTime(text)))
        guard !Task.isCancelled else { return }
        withAnimation(.easeOut(duration: 0.25)) { line = nil }
    }

    /// Released past the line: the gap is pinned at 72pt and the clock's hands race a day ahead. The first pull of a launch comes back with one moment;
    /// later ones find nothing and say so. The third within a minute does not jump at all.
    private func refresh() async {
        let nag = countPull() && !waiting  // a moment still waiting comes first
        (hold, holding, line, fading) = (pullAt, true, nil, false)
        jumpStart = nag ? nil : .now
        debugFlag(0, true)
        if !nag {
            try? await Task.sleep(for: .seconds(PullClock.jumpTime))
            guard !Task.isCancelled else { return }
        }
        debugFlag(1, true)
        if waiting {
            debugFlag(2, true)
            jumpStart = nil
            withAnimation(.easeOut(duration: 0.25)) { fading = true }
            withAnimation(.settle) { bringArriving(); hold = 0 }
        } else {
            say(nag ? Self.relax : Self.nothingNew)
            try? await Task.sleep(for: .seconds(lineTime(nag ? Self.relax : Self.nothingNew)))
            guard !Task.isCancelled else { return }
            jumpStart = nil  // the date comes back to today, then gap, clock and line leave together
            try? await Task.sleep(for: .milliseconds(200))
            guard !Task.isCancelled else { return }
            withAnimation(.easeOut(duration: 0.25)) { fading = true; hold = 0 }
        }
        try? await Task.sleep(for: .milliseconds(300))
        guard !Task.isCancelled else { return }
        (holding, fading, line) = (false, false, nil)
        debugFlag(0, false); debugFlag(1, false)
    }

    private func endHold() {
        refreshing?.cancel()
        jumpStart = nil
        withAnimation(.settle) { (hold, holding, line, fading) = (0, false, nil, false) }
        debugFlag(0, false); debugFlag(1, false)
    }
}

/// Recordings only: set or clear a bit of the strip's state flags.
@inline(__always) func debugFlag(_ bit: Int, _ on: Bool) {
    #if DEBUG
    debugFlags = on ? debugFlags | 1 << bit : debugFlags & ~(1 << bit)
    #endif
}

import SwiftUI

nonisolated let feedSpace = "feed"

/// The logo as two single-colour vectors: the body in Text 1, the dot in Pomegranate. The wordmark's 24pt cap height is 20pt of this viewBox.
private struct Wordmark: View {
    @ScaledMetric(relativeTo: .title2) private var height = 20

    var body: some View {
        ZStack {
            Image("wordmark-body").resizable().scaledToFit().foregroundStyle(.text1)
            Image("wordmark-dot").resizable().scaledToFit().foregroundStyle(.pomegranate).accessibilityHidden(true)
        }
        .frame(height: height).accessibilityElement(children: .ignore).accessibilityLabel("Nah?").accessibilityAddTraits(.isImage)
    }
}

struct FeedView: View {
    let circle: Circle
    @AppStorage("leftHand") private var leftHand = false
    @State private var plusOpen = false
    @Namespace private var zoom
    @State private var focus: Focus?
    @State private var reacting = Reacting()
    @State private var labelYs: [Int: CGFloat] = [:]
    @State private var middleY: CGFloat = 0
    @State private var scrolling = false
    /// How far the feed is pulled down past its top.
    @State private var pull: CGFloat = 0
    /// The gap the pull's mocked load holds open, and the clock that sits in it.
    @State private var hold: CGFloat = 0
    /// From release until the load resolves; the refresh clock and the gap both hang on this and the pull, never on the scroll physics.
    @State private var holding = false
    /// Where the scrolling clock's dial sits in the scroll view, and whether it is on show (labels near it step aside).
    @State private var clockMid: CGFloat = 0
    @State private var clockShown = false
    @State private var fading = false
    @State private var arrived: Moment?
    /// What this person posted from the composer, newest first, above everything else.
    @State private var posted: [Moment] = []
    /// Reduce Motion: the load resolved; the moment is inserted once the spinner has retracted (the pull is back at 0).
    @State private var arrivalPending = false
    @State private var arrivedShown = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var position = ScrollPosition()
    #if DEBUG
    private let demoReduce = UserDefaults.standard.bool(forKey: "reduceMotionDemo")
    #else
    private let demoReduce = false
    #endif
    private var reduced: Bool { reduceMotion || demoReduce }
    private let pullAt: CGFloat = 72
    private var pulling: Bool { refreshClockVisible(holding: holding, pull: pull) }
    private var nearest: Int? { reduced ? nearestLabelID(labels: clockLabels, middleY: middleY) : nil }
    private var clockLabels: [ClockLabel] {
        (posted + (arrived.map { [$0] } ?? []) + circle.moments).compactMap { m in labelYs[m.id].map { ClockLabel(id: m.id, y: $0, time: m.at) } }
    }

    var body: some View {
        ZStack {
            Color.surface2.ignoresSafeArea()
            VStack(spacing: 0) {
                header
                Rectangle().fill(.surface4).frame(height: 1)
                feed.overlay(alignment: .leading) {
                    if !reduced && !plusOpen {
                        TimelineClockLayer(labels: clockLabels, middleY: middleY, scrolling: scrolling && !pulling, shown: $clockShown).frame(width: Lane.width)
                            .opacity(pulling ? 0 : 1)  // the pull has its own clock
                    }
                }
                .overlay(alignment: .topLeading) {
                    if !reduced && pulling {
                        PullClock().frame(width: Lane.clockWidth)
                            .offset(y: min(refreshGap(hold: hold, pull: pull), pullAt) - 56)  // rides the top of the gap, 12pt above the first moment
                            .opacity(fading ? 0 : holding ? 1 : min(pull / pullAt, 1))
                    }
                }
                .clipped()
            }
            .blur(radius: plusOpen ? 12 : 0)
            .accessibilityHidden(plusOpen || hosting)  // the open menu is modal: the blurred feed behind it is not for VoiceOver or the audit
            .animation(reduced ? nil : .easeOut(duration: 0.25), value: plusOpen)
            .onChange(of: plusOpen) { reacting.open = nil }
            PlusMenu(isOpen: $plusOpen, leftHand: leftHand, me: circle.me, onPost: post).accessibilityHidden(hosting)
            if reduced, let focus {  // Reduce Motion: a 250ms crossfade in place, not the system's zoom
                FocusView(focus: focus, onClose: { withAnimation(.easeInOut(duration: 0.25)) { self.focus = nil } }, isMine: focus.moment.by == circle.me)
                    .transition(.opacity).zIndex(10)
            }
            #if DEBUG
            if UserDefaults.standard.bool(forKey: "debugStrip") { DebugStrip() }
            #endif
        }
        .environment(reacting)
        .environment(\.reducedMotion, reduced)
        .fullScreenCover(item: Binding(get: { reduced ? nil : focus }, set: { focus = $0 })) { f in
            FocusView(focus: f, isMine: f.moment.by == circle.me).navigationTransition(.zoom(sourceID: f, in: zoom))
                .environment(reacting).environment(\.reducedMotion, reduced)  // a cover does not inherit the feed's environment
        }
    }

    /// Focus is open and hosted here (Reduce Motion): everything behind it is out of reach of VoiceOver.
    private var hosting: Bool { reduced && focus != nil }

    private func open(_ f: Focus) {
        reacting.open = nil  // an open reaction row folds first
        if reduced { withAnimation(.easeInOut(duration: 0.25)) { focus = f } } else { focus = f }
    }

    private var header: some View {
        ZStack {
            HStack {
                HStack(spacing: -8) {
                    ForEach(circle.people.dropFirst().prefix(3)) { p in
                        Avatar(person: p, size: 24).overlay { SwiftUI.Circle().stroke(Color.surface2, lineWidth: 1.5) }
                    }
                }
                Spacer()
                Avatar(person: circle.me, size: 32)
            }
            Wordmark()
        }
        .padding(.horizontal, 16).padding(.vertical, 14)
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)  // chrome: the wordmark and faces must not meet
    }

    private var feed: some View {
        let held = hold
        return ScrollView {
            VStack(spacing: 0) {
                ForEach(posted) {
                    row($0, arriving: true).transition(reduced ? .opacity.animation(.easeOut(duration: 0.25)) : .identity)
                }
                if let arrived {
                    row(arrived, arriving: true).opacity(arrivedShown ? 1 : 0)
                }
                VStack(spacing: 0) {
                    ForEach(circle.moments) { row($0) }
                    VStack(alignment: .leading, spacing: 12) {
                        EndOfFeedSprig(still: reduced)
                        Text("You're all caught up.").font(.marker).foregroundStyle(.text2)
                    }
                    .padding(.leading, Lane.content).padding(.top, 8).frame(maxWidth: .infinity, alignment: .leading)
                }
                .scrollTargetLayout()
            }
            .visualEffect { c, p in  // the held gap, arrived moment and all: what the native pull leaves of 72pt is filled in, without a jump on release
                let top = max(0, p.frame(in: .scrollView).minY)
                return c.offset(y: refreshGap(hold: held, pull: top) - top)
            }
            .coordinateSpace(.named(feedSpace))
            .padding(.bottom, 104)  // clears the 56pt + 24pt above the safe area, with room
        }
        .scrollDisabled(plusOpen)
        .simultaneousGesture(SpatialTapGesture(coordinateSpace: .global).onEnded {  // a tap anywhere else folds the open row
            if reacting.open != nil, reacting.outside($0.location) { reacting.open = nil }
        })
        .onScrollGeometryChange(for: CGFloat.self, of: {
            $0.contentOffset.y + ($0.containerSize.height + $0.contentInsets.top - $0.contentInsets.bottom) / 2
        }, action: { middleY = $1 })
        .onScrollGeometryChange(for: CGFloat.self, of: { ($0.containerSize.height + $0.contentInsets.top - $0.contentInsets.bottom) / 2 }, action: { clockMid = $1 })
        .onScrollGeometryChange(for: CGFloat.self, of: { max(0, -($0.contentOffset.y + $0.contentInsets.top)) }, action: { pull = $1 })
        #if DEBUG
        .onScrollGeometryChange(for: CGFloat.self, of: { $0.contentOffset.y + $0.contentInsets.top }, action: { debugOffset = $1; debugFlag(4, $1 < -72) })
        #endif
        .onScrollPhaseChange { old, phase in
            scrolling = phase.isScrolling
            if phase.isScrolling { reacting.open = nil }
            if !reduced, old == .interacting, phase != .interacting, pull >= pullAt, !holding { Task { await refresh() } }
        }
        .sensoryFeedback(.impact(weight: .light), trigger: pull >= pullAt) { _, past in past && !reduced }
        .refreshable(if: reduced) { await refreshReduced() }
        .onChange(of: pull) { _, now in
            // The spinner is gone: the rows below take their final place in one frame, and only the new row fades in.
            guard arrivalPending, now == 0 else { return }
            arrivalPending = false
            withTransaction(Transaction(animation: nil)) { arrivedShown = false; arrived = circle.arriving }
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
        MomentRow(moment: m, isMine: m.by == circle.me, focus: FocusLink(space: zoom, open: open), emphasis: m.id == nearest, motion: !reduced, arriving: arriving,
                  clockMid: clockMid, clockAmount: clockShown && !pulling && !reduced ? 1 : 0,
                  labelY: Binding(get: { labelYs[m.id] ?? 0 }, set: { labelYs[m.id] = $0 }))
    }

    /// The sheet has left: the moment lands at the top on the arrival motion, or crossfades in place under Reduce Motion.
    private func post(_ m: Moment) {
        meas("MEAS post \(CACurrentMediaTime())")
        position.scrollTo(edge: .top)
        if reduced { withTransaction(Transaction(animation: nil)) { posted.insert(m, at: 0) } }
        else { withAnimation(.settle) { posted.insert(m, at: 0) } }
    }

    private func refreshReduced() async {
        // SwiftUI cancels a refresh task whenever the view updates, and a cancelled sleep returns at once.
        await Task { try? await Task.sleep(for: .milliseconds(1200)) }.value
        if arrived == nil { arrivalPending = true }
    }

    /// Released past the line: pin the gap at 72pt for a mocked load of 1.2s. The first pull of a launch brings one moment; later ones find nothing.
    /// Either way the clock starts its 250ms fade the instant the load resolves; with nothing new the gap closes in those same 250ms.
    private func refresh() async {
        (hold, holding) = (pullAt, true)
        debugFlag(0, true)
        try? await Task.sleep(for: .milliseconds(1200))
        debugFlag(1, true)
        withAnimation(.easeOut(duration: 0.25)) { fading = true }
        if arrived == nil {
            debugFlag(2, true)
            withAnimation(.settle) { arrived = circle.arriving; hold = 0 }
        } else {
            withAnimation(.easeOut(duration: 0.25)) { hold = 0 }
        }
        try? await Task.sleep(for: .milliseconds(300))
        (holding, fading) = (false, false)
        debugFlag(0, false); debugFlag(1, false)
    }
}

/// Recordings only: set or clear a bit of the strip's state flags.
@inline(__always) func debugFlag(_ bit: Int, _ on: Bool) {
    #if DEBUG
    debugFlags = on ? debugFlags | 1 << bit : debugFlags & ~(1 << bit)
    #endif
}

func meas(_ s: String) {  // TEMP
    if let h = FileHandle(forWritingAtPath: "/tmp/nahmeas.log") ?? { FileManager.default.createFile(atPath: "/tmp/nahmeas.log", contents: nil); return FileHandle(forWritingAtPath: "/tmp/nahmeas.log") }() { h.seekToEndOfFile(); h.write((s + "\n").data(using: .utf8)!) }
}

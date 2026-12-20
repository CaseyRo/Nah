import SwiftUI
import os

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
    @State private var labelYs: [Int: CGFloat] = [:]
    @State private var middleY: CGFloat = 0
    @State private var scrolling = false
    /// How far the feed is pulled down past its top.
    @State private var pull: CGFloat = 0
    /// The gap the pull's mocked load holds open, and the clock that sits in it.
    @State private var hold: CGFloat = 0
    @State private var refreshing = false
    @State private var fading = false
    @State private var arrived: Moment?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    #if DEBUG
    @State private var position = ScrollPosition()
    private let demoReduce = UserDefaults.standard.bool(forKey: "reduceMotionDemo")
    #else
    private let demoReduce = false
    #endif
    private var reduced: Bool { reduceMotion || demoReduce }
    private let pullAt: CGFloat = 72
    private var pulling: Bool { pull > 0 || refreshing }
    private var nearest: Int? { reduced ? nearestLabelID(labels: clockLabels, middleY: middleY) : nil }
    private var clockLabels: [ClockLabel] {
        ((arrived.map { [$0] } ?? []) + circle.moments).compactMap { m in labelYs[m.id].map { ClockLabel(id: m.id, y: $0, time: m.at) } }
    }

    var body: some View {
        ZStack {
            Color.surface2.ignoresSafeArea()
            VStack(spacing: 0) {
                header
                Rectangle().fill(.surface4).frame(height: 1)
                feed.overlay(alignment: .leading) {
                    if !reduced && !plusOpen {
                        TimelineClockLayer(labels: clockLabels, middleY: middleY, scrolling: scrolling && !pulling).frame(width: Lane.width)
                            .opacity(pulling ? 0 : 1)  // the pull has its own clock
                    }
                }
                .overlay(alignment: .topLeading) {
                    if !reduced && pulling {
                        PullClock().frame(width: Lane.width)
                            .offset(y: min(max(pull, refreshing ? pullAt : 0), pullAt) - 60)  // rides the top of the gap, 12pt above the first moment
                            .opacity(fading ? 0 : refreshing ? 1 : min(pull / pullAt, 1))
                    }
                }
                .clipped()
            }
            .blur(radius: plusOpen ? 12 : 0)
            .accessibilityHidden(plusOpen)  // the open menu is modal: the blurred feed behind it is not for VoiceOver or the audit
            .animation(reduced ? nil : .easeOut(duration: 0.25), value: plusOpen)
            PlusMenu(isOpen: $plusOpen, leftHand: leftHand)
        }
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
                if let arrived {
                    row(arrived, arriving: true).transition(reduced ? .opacity : .identity)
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
                .visualEffect { c, p in  // the held gap: what the native pull leaves of 72pt, filled in without a jump on release
                    let top = p.frame(in: .scrollView).minY - p.frame(in: .named(feedSpace)).minY
                    return c.offset(y: max(0, held - max(0, top)))
                }
            }
            .coordinateSpace(.named(feedSpace))
            .padding(.bottom, 104)  // clears the 56pt + 24pt above the safe area, with room
        }
        .scrollDisabled(plusOpen)
        .onScrollGeometryChange(for: CGFloat.self, of: {
            $0.contentOffset.y + ($0.containerSize.height + $0.contentInsets.top - $0.contentInsets.bottom) / 2
        }, action: { middleY = $1 })
        .onScrollGeometryChange(for: CGFloat.self, of: { max(0, -($0.contentOffset.y + $0.contentInsets.top)) }, action: { pull = $1 })
        .onScrollPhaseChange { old, phase in
            scrolling = phase.isScrolling
            if !reduced, old == .interacting, phase != .interacting, pull >= pullAt, !refreshing { Task { await refresh() } }
        }
        .sensoryFeedback(.impact(weight: .light), trigger: pull >= pullAt) { _, past in past && !reduced }
        .refreshable(if: reduced) { await refreshReduced() }
        #if DEBUG
        .scrollPosition($position)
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
        MomentRow(moment: m, isMine: m.by == circle.me, emphasis: m.id == nearest, motion: !reduced, arriving: arriving,
                  labelY: Binding(get: { labelYs[m.id] ?? 0 }, set: { labelYs[m.id] = $0 }))
    }

    private func refreshReduced() async {
        Logger(subsystem: "nahdebug", category: "d").notice("DBG start \(arrived == nil)")
        try? await Task.sleep(for: .milliseconds(1200))
        Logger(subsystem: "nahdebug", category: "d").notice("DBG slept \(Task.isCancelled) \(arrived == nil)")
        if arrived == nil { withAnimation(.easeInOut(duration: 0.25)) { arrived = circle.arriving } }
    }

    /// Released past the line: hold the gap at 72pt for a mocked load of 1.2s. The first pull of a launch brings one moment; later ones find nothing.
    private func refresh() async {
        (hold, refreshing) = (pullAt, true)
        try? await Task.sleep(for: .milliseconds(1200))
        withAnimation(.easeOut(duration: 0.25)) { fading = true }
        if arrived == nil {
            withAnimation(.settle) { arrived = circle.arriving; hold = 0 }
        } else {
            withAnimation(.easeOut(duration: 0.25)) { hold = 0 }
        }
        try? await Task.sleep(for: .milliseconds(300))
        (refreshing, fading) = (false, false)
    }
}

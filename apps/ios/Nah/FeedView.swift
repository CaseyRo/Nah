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
    @State private var labelYs: [Int: CGFloat] = [:]
    @State private var middleY: CGFloat = 0
    @State private var scrolling = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    #if DEBUG
    @State private var position = ScrollPosition()
    private let demoReduce = UserDefaults.standard.bool(forKey: "reduceMotionDemo")
    #else
    private let demoReduce = false
    #endif
    private var reduced: Bool { reduceMotion || demoReduce }
    private var clockLabels: [ClockLabel] {
        circle.moments.compactMap { m in labelYs[m.id].map { ClockLabel(id: m.id, y: $0, time: m.at) } }
    }

    var body: some View {
        ZStack {
            Color.surface2.ignoresSafeArea()
            VStack(spacing: 0) {
                header
                Rectangle().fill(.surface4).frame(height: 1)
                feed.overlay(alignment: .leading) {
                    if !reduced && !plusOpen {
                        TimelineClockLayer(labels: clockLabels, middleY: middleY, scrolling: scrolling).frame(width: Lane.width)
                    }
                }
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
        let nearest = reduced ? nearestLabelID(labels: clockLabels, middleY: middleY) : nil
        return ScrollView {
            VStack(spacing: 0) {
                ForEach(circle.moments) { m in
                    MomentRow(moment: m, isMine: m.by == circle.me, emphasis: m.id == nearest, labelY: Binding(get: { labelYs[m.id] ?? 0 }, set: { labelYs[m.id] = $0 }))
                }
                VStack(alignment: .leading, spacing: 12) {
                    EndOfFeedSprig()
                    Text("You're all caught up.").font(.marker).foregroundStyle(.text2)
                }
                .padding(.leading, Lane.content).padding(.top, 8).frame(maxWidth: .infinity, alignment: .leading)
            }
            .scrollTargetLayout()
            .coordinateSpace(.named(feedSpace))
            .padding(.bottom, 104)  // clears the 56pt + 24pt above the safe area, with room
        }
        .scrollDisabled(plusOpen)
        .onScrollGeometryChange(for: CGFloat.self, of: {
            $0.contentOffset.y + ($0.containerSize.height + $0.contentInsets.top - $0.contentInsets.bottom) / 2
        }, action: { middleY = $1 })
        .onScrollPhaseChange { _, phase in scrolling = phase.isScrolling }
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
        }
        #endif
    }
}

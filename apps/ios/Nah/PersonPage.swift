import SwiftUI

/// One person's moments (DESIGN.md, A person's page): the head, then the feed's two lanes, five at a time. Nothing is counted.
struct PersonPage: View {
    let person: Person
    /// All of theirs, newest first.
    let moments: [Moment]
    let isMine: Bool
    let focus: FocusLink
    /// Ends the connection with them; nil on your own page.
    var end: (() -> Void)? = nil
    @State private var asking = false
    /// "End connection" was chosen; it happens once the question has left.
    @State private var ending = false
    @State private var askHeight: CGFloat = 240
    @AccessibilityFocusState private var questionFocused: Bool
    @State private var pages = 1
    @State private var labelYs: [Int: CGFloat] = [:]
    @State private var middleY: CGFloat = 0
    @State private var clockMid: CGFloat = 0
    @State private var scrolling = false
    @State private var clockShown = false
    @State private var position = ScrollPosition()
    @Environment(Reacting.self) private var reacting
    @Environment(\.reducedMotion) private var reduced

    private var shown: ArraySlice<Moment> { moments.prefix(pages * pageLength) }
    private var clockLabels: [ClockLabel] { shown.compactMap { m in labelYs[m.id].map { ClockLabel(id: m.id, y: $0, time: m.at) } } }
    /// Their first moment, the answer they gave on arriving.
    private var first: String? { if case .text(_, let words) = moments.last?.body { words } else { nil } }

    var body: some View {
        let nearest = reduced ? nearestLabelID(labels: clockLabels, middleY: middleY) : nil
        let dated = Set(shown.indices.filter { $0 == 0 || !Calendar.current.isDate(shown[$0].at, inSameDayAs: shown[$0 - 1].at) }.map { shown[$0].id })
        ScrollView {
            VStack(spacing: 0) {
                head
                Rectangle().fill(.surface4).frame(height: 1)
                VStack(spacing: 0) {
                    ForEach(shown) { m in
                        MomentRow(moment: m, isMine: isMine, focus: focus, emphasis: m.id == nearest, motion: !reduced, onPage: true, dated: dated.contains(m.id),
                                  clockMid: clockMid, clockAmount: clockShown && !reduced ? 1 : 0,
                                  labelY: Binding(get: { labelYs[m.id] ?? 0 }, set: { labelYs[m.id] = $0 }))
                    }
                }
                .scrollTargetLayout()
                if shown.count < moments.count {
                    Button { pages += 1 } label: {
                        Text("Show earlier moments").font(.label).foregroundStyle(.text2).frame(minHeight: 44).contentShape(.rect)
                    }
                    .buttonStyle(PressStyle()).accessibilityIdentifier("page.earlier")
                    .padding(.leading, Lane.content).padding(.top, 8).frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .coordinateSpace(.named(feedSpace))
            .padding(.bottom, 40)
        }
        .scrollPosition($position)
        .simultaneousGesture(SpatialTapGesture(coordinateSpace: .global).onEnded {  // a tap anywhere else folds the open row
            if reacting.open != nil, reacting.outside($0.location) { reacting.open = nil }
        })
        .onScrollGeometryChange(for: CGFloat.self, of: {
            $0.contentOffset.y + ($0.containerSize.height + $0.contentInsets.top - $0.contentInsets.bottom) / 2
        }, action: { middleY = $1 })
        .onScrollGeometryChange(for: CGFloat.self, of: { ($0.containerSize.height + $0.contentInsets.top - $0.contentInsets.bottom) / 2 }, action: { clockMid = $1 })
        .onScrollPhaseChange { _, phase in
            scrolling = phase.isScrolling
            if phase.isScrolling { reacting.open = nil }
        }
        .overlay(alignment: .leading) {
            if !reduced { TimelineClockLayer(labels: clockLabels, middleY: middleY, scrolling: scrolling, shown: $clockShown).frame(width: Lane.width) }
        }
        // The page scrolls under the status bar and under the back control; both stand on solid ground.
        .overlay(alignment: .top) { Color.clear.frame(height: 0).background(.surface2, ignoresSafeAreaEdges: .top) }
        .overlay(alignment: .topLeading) { BackButton() }
        .overlay(alignment: .topTrailing) { if end != nil { more } }
        .sheet(isPresented: $asking, onDismiss: { if ending { end?() } }) { question }
        .background(Color.surface2.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .environment(\.onPage, true)
        #if DEBUG
        .task {  // `-demoScrollTo 107` (with -demoPerson): every page shown, that moment in the middle, for stills
            let id = UserDefaults.standard.integer(forKey: "demoScrollTo")
            if moments.contains(where: { $0.id == id }) { pages = 10; try? await Task.sleep(for: .seconds(1)); position.scrollTo(id: id, anchor: .center) }
        }
        #endif
    }

    private var more: some View {
        Menu {
            Button("End connection", role: .destructive) { asking = true }
        } label: {
            Image(systemName: "ellipsis").font(.system(size: 20, weight: .semibold)).foregroundStyle(.text1)
                .frame(width: 44, height: 44).contentShape(.circle)
                .background(.surface2, in: .circle)  // solid, as photos pass under it
        }
        .padding(.trailing, 10)
        .accessibilityLabel("More").accessibilityIdentifier("page.more")
        .accessibilitySortPriority(1)
    }

    private var question: some View {
        ScrollView {
            Question(yes: "End connection", yesID: "page.end", onYes: { ending = true; asking = false },
                     no: "Stay connected", noID: "page.stay", onNo: { asking = false }, lines: true) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("End your connection with \(person.name)?").font(.marker).foregroundStyle(.text1)
                        .accessibilityAddTraits(.isHeader).accessibilityIdentifier("page.question")
                    Text("You leave each other's circle, and neither of you sees the other's moments. Nah? doesn't tell \(person.name).")
                        .font(.marker).foregroundStyle(.text2)
                }
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityElement(children: .combine).accessibilityFocused($questionFocused)
            }
            .padding(.horizontal, 20).padding(.top, 8).padding(.bottom, 12)
            .onGeometryChange(for: CGFloat.self, of: { $0.size.height }, action: { askHeight = $0 })
        }
        .scrollBounceBehavior(.basedOnSize)
        .padding(.top, 24)  // scrolled words stay clear of the handle
        .presentationDetents([.height(askHeight + 24)])
        .presentationCornerRadius(12)
        .presentationDragIndicator(.visible)
        .presentationBackground(.surface1)
        .task {
            try? await Task.sleep(for: .milliseconds(600))  // once the sheet has arrived
            questionFocused = true
        }
    }

    private var head: some View {
        VStack(alignment: .leading, spacing: 0) {
            Avatar(person: person, size: 80, scales: false)
            Text(person.name).font(.headline24).tracking(-0.24).foregroundStyle(.text1).padding(.top, 16)
            if let about = person.about { Text(about).font(.nahCaption).foregroundStyle(.text2).padding(.top, 8) }
            if let first { Text("\u{201C}\(first)\u{201D}").font(.moment).lineSpacing(3).foregroundStyle(.text1).padding(.top, 24) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.leading, Lane.content).padding(.trailing, 16).padding(.top, 52).padding(.bottom, 24)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel([person.name, person.about?.replacingOccurrences(of: " · ", with: ", "), first].compactMap { $0 }.joined(separator: ". "))
        .accessibilityAddTraits(.isHeader)
        .accessibilityIdentifier("page.head")
    }
}

/// A pushed page's way back, over a hidden navigation bar.
struct BackButton: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Button { dismiss() } label: {
            Image(systemName: "chevron.left").font(.system(size: 20, weight: .semibold)).foregroundStyle(.text1)
                .frame(width: 44, height: 44).contentShape(.rect)
                // Solid ground as wide as the time lane: the only thing that passes here is the lane's own times.
                .background(alignment: .leading) { Color.surface2.frame(width: Lane.rail - 8).offset(x: -10) }
        }
        .buttonStyle(PressStyle()).padding(.leading, 10)
        .accessibilityLabel("Back").accessibilityIdentifier("page.back")
        .accessibilitySortPriority(1000)  // read first, as it stands first
    }
}

/// Hiding the navigation bar turns off the system's swipe back from the left edge; this turns it on again.
/// It sits in the feed, which outlives every page, as the recogniser holds its delegate weakly.
struct EdgeSwipeBack: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> Controller { Controller() }
    func updateUIViewController(_ controller: Controller, context: Context) {}

    final class Controller: UIViewController, UIGestureRecognizerDelegate {
        override func viewDidAppear(_ animated: Bool) {
            super.viewDidAppear(animated)
            navigationController?.interactivePopGestureRecognizer?.delegate = self
        }

        // With nothing pushed, a swipe that began would leave the stack stuck.
        func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool { (navigationController?.viewControllers.count ?? 0) > 1 }
    }
}

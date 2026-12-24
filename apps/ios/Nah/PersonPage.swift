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
    /// Opens Edit; only on your own page.
    var edit: (() -> Void)? = nil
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
    /// Where the head is on the screen; only read on a page with a header photo.
    @State private var scroll = HeadScroll()
    @State private var headHeight: CGFloat = 400
    @State private var wordsHeight: CGFloat = 0
    @Environment(Reacting.self) private var reacting
    @Environment(\.reducedMotion) private var reduced

    private var shown: ArraySlice<Moment> { moments.prefix(pages * pageLength) }
    private var clockLabels: [ClockLabel] { shown.compactMap { m in labelYs[m.id].map { ClockLabel(id: m.id, y: $0, time: m.at) } } }
    /// Their first moment, the answer they gave on arriving.
    private var first: String? { quote(of: person, moments: moments) }
    private var header: Image? { person.cover.map(Image.init(uiImage:)) ?? person.header.map({ Image($0) }) }
    private var hasHeader: Bool { header != nil }

    /// The photo is still under the status bar or the controls.
    private var photoUnderBar: Bool { hasHeader && scroll.offset < headHeight }
    /// How far down from the controls' top the photo still reaches: Back's lane ground starts below it.
    private var photoFoot: CGFloat { !hasHeader ? 0 : min(44, max(0, headHeight - scroll.offset)) }

    /// The clock's date would not read on a photo: it waits until the head's foot is above the dial.
    private var clockOnPhoto: Bool { hasHeader && headHeight - scroll.offset > clockMid - 30 }

    var body: some View {
        let nearest = reduced ? nearestLabelID(labels: clockLabels, middleY: middleY) : nil
        let dated = Set(shown.indices.filter { $0 == 0 || !Calendar.current.isDate(shown[$0].at, inSameDayAs: shown[$0 - 1].at) }.map { shown[$0].id })
        ScrollView {
            VStack(spacing: 0) {
                head
                if !hasHeader { Rectangle().fill(.surface4).frame(height: 1) }
                VStack(spacing: 0) {
                    ForEach(shown) { m in
                        MomentRow(moment: m, isMine: isMine, focus: focus, emphasis: m.id == nearest, motion: !reduced, onPage: true, dated: dated.contains(m.id),
                                  clockMid: clockMid, clockAmount: clockShown && !reduced && !clockOnPhoto ? 1 : 0,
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
        .onScrollGeometryChange(for: HeadScroll.self, of: {
            HeadScroll(offset: $0.contentOffset.y + $0.contentInsets.top, inset: $0.contentInsets.top)
        }, action: { if hasHeader || isMine { scroll = $1 } })  // yours can gain a photo while it is up
        .onScrollGeometryChange(for: CGFloat.self, of: { ($0.containerSize.height + $0.contentInsets.top - $0.contentInsets.bottom) / 2 }, action: { clockMid = $1 })
        .onScrollPhaseChange { _, phase in
            scrolling = phase.isScrolling
            if phase.isScrolling { reacting.open = nil }
        }
        .overlay(alignment: .leading) {
            if !reduced {
                TimelineClockLayer(labels: clockLabels, middleY: middleY, scrolling: scrolling, shown: $clockShown)
                    .frame(width: Lane.width).opacity(clockOnPhoto ? 0 : 1)
            }
        }
        // The page scrolls under the status bar and under the back control; both stand on solid ground.
        // Over a header photo it is the photo's fade instead, solid Ink once the head's words come up under it.
        .overlay(alignment: .top) {
            Color.clear.frame(height: 0).background(.surface2, ignoresSafeAreaEdges: .top).opacity(photoUnderBar ? 0 : 1)
        }
        .overlay(alignment: .top) { if hasHeader { barFade } }
        .overlay(alignment: .topLeading) { BackButton(onPhoto: photoUnderBar, photoFoot: photoFoot) }
        .overlay(alignment: .topTrailing) { if end != nil { more } else if let edit { editButton(edit) } }
        .sheet(isPresented: $asking, onDismiss: { if ending { end?() } }) { question }
        .background(Color.surface2.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .toolbarColorScheme(photoUnderBar ? .dark : nil, for: .statusBar)
        .animation(.easeOut(duration: 0.2), value: photoUnderBar)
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
                .discTarget(photoUnderBar).contentShape(.circle)
                .background(photoUnderBar ? Color.clear : .surface2, in: .circle)  // solid, as photos pass under it
        }
        .padding(.trailing, 10)
        .accessibilityLabel("More").accessibilityIdentifier("page.more")
        .accessibilitySortPriority(1)
    }

    /// Where More is on someone else's page: on a Surface 1 pill over the photo, on the ground otherwise.
    private func editButton(_ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text("Edit").font(.label).foregroundStyle(.text1)
                .padding(.horizontal, 14).frame(minWidth: 44, minHeight: 32)
                .background(photoUnderBar ? Color.surface1 : .surface2, in: .capsule)  // solid, as photos pass under it
                .frame(minHeight: 44).contentShape(.rect)
        }
        .buttonStyle(PressStyle()).padding(.trailing, 16)
        .dynamicTypeSize(...DynamicTypeSize.accessibility2)  // it must not reach the face
        .accessibilityIdentifier("page.edit")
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

    /// Behind the status bar while a header photo is under it.
    private var barFade: some View {
        let words = scroll.offset > headHeight - wordsHeight  // they have reached the status bar
        return VStack(spacing: 0) {
            Color.ink.opacity(words ? 1 : HeaderFade.status).frame(height: scroll.inset)
            LinearGradient(colors: [.ink.opacity(HeaderFade.status), .clear], startPoint: .top, endPoint: .bottom)
                .frame(height: 48).opacity(words ? 0 : 1)
        }
        .offset(y: -scroll.inset)
        .opacity(photoUnderBar ? 1 : 0)
        .animation(.easeOut(duration: 0.2), value: words)
        .allowsHitTesting(false).accessibilityHidden(true)
    }

    /// Filling the head and on up behind the status bar; pulled down, it grows from its foot.
    private func photo(_ image: Image) -> some View {
        let height = headHeight + scroll.inset
        return Color.clear.frame(height: height)
            .overlay { image.resizable().scaledToFill().accessibilityHidden(true) }
            .clipped()
            .scaleEffect(reduced ? 1 : 1 + max(0, -scroll.offset) / height, anchor: .bottom)
            .allowsHitTesting(false)
    }

    private var head: some View {
        VStack(alignment: .leading, spacing: 0) {
            Avatar(person: person, size: 80, scales: false)
            Text(person.ownName).font(.headline24).tracking(-0.24).foregroundStyle(.text1).padding(.top, 16)
            if let about = person.about {
                Text(about).font(.nahCaption).foregroundStyle(hasHeader ? .text1 : .text2).padding(.top, 8)  // Text 2 is too faint on a photo
            }
            if let first { Text("\u{201C}\(first)\u{201D}").font(.moment).lineSpacing(3).foregroundStyle(.text1).padding(.top, 24) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.leading, Lane.content).padding(.trailing, 16).padding(.bottom, 24)
        .modifier(OnPhoto(on: hasHeader))
        .onGeometryChange(for: CGFloat.self, of: { $0.size.height }, action: { wordsHeight = $0 })
        .padding(.top, 52)
        // With a photo the head is at least 400pt from the screen's top edge.
        .frame(minHeight: hasHeader ? max(0, 400 - scroll.inset) : nil, alignment: .bottom)
        .onGeometryChange(for: CGFloat.self, of: { $0.size.height }, action: { headHeight = $0 })
        .accessibilityElement(children: .ignore)
        .accessibilityLabel([person.ownName, person.about?.replacingOccurrences(of: " · ", with: ", "), first].compactMap { $0 }.joined(separator: ". "))
        .accessibilityAddTraits(.isHeader)
        .accessibilityIdentifier("page.head")
        // Outside the element: the uncropped picture would otherwise set the head's VoiceOver frame.
        .background(alignment: .bottom) { if let header { photo(header) } }
    }
}

/// How far a page has scrolled from rest (negative when pulled down) and the status bar's height.
private struct HeadScroll: Equatable { var offset: CGFloat = 0, inset: CGFloat = 0 }

/// The head's words over a photo: light in both modes, on an Ink fade that is measured (Theme.swift).
private struct OnPhoto: ViewModifier {
    let on: Bool

    func body(content: Content) -> some View {
        if on {
            content.environment(\.colorScheme, .dark).background {
                VStack(spacing: 0) {
                    LinearGradient(colors: [.clear, .ink.opacity(HeaderFade.words)], startPoint: .top, endPoint: .bottom).frame(height: HeaderFade.rise)
                    Color.ink.opacity(HeaderFade.words)
                }
            }
        } else {
            content
        }
    }
}

/// A pushed page's way back, over a hidden navigation bar.
struct BackButton: View {
    /// What it does where nothing was pushed.
    var action: (() -> Void)? = nil
    /// A header photo lies under it: it stands on focus's disc instead of the lane's ground.
    var onPhoto = false
    /// The photo's foot, from the button's top: the ground covers only what is below it.
    var photoFoot: CGFloat = 0
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Button { if let action { action() } else { dismiss() } } label: {
            Image(systemName: "chevron.left").font(.system(size: 20, weight: .semibold)).foregroundStyle(.text1)
                .discTarget(onPhoto)
                // Solid ground as wide as the time lane: the only thing that passes here is the lane's own times.
                .background(alignment: .bottomLeading) {
                    Color.surface2.frame(width: Lane.rail - 8, height: 44 - photoFoot).offset(x: -10)
                        .transaction { $0.animation = nil }  // it follows the scroll, not the disc's fade
                }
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

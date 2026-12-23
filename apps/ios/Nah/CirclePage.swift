import SwiftUI
import UIKit

/// Everyone on one ring around you (DESIGN.md, Your circle). Points are face centres.
nonisolated struct Ring {
    static let meFace: CGFloat = 96
    /// From a face's edge to its name.
    static let gap: CGFloat = 6
    let face: CGFloat
    let me: CGPoint
    /// Clockwise from the top, in the order of the names given.
    let seats: [CGPoint]
    let line: CGRect
}

/// The ring for these names in the space under the title, or nil when it is the wall: more than twelve, accessibility text,
/// or no way to place everyone without covering a face or a name.
nonisolated func circleRing(names: [CGSize], you: CGSize, area: CGSize, largeText: Bool) -> Ring? {
    guard !largeText, !names.isEmpty, names.count <= 12 else { return nil }
    let face: CGFloat = names.count <= 6 ? 80 : 68
    let nameHeight = names.map(\.height).max()!
    let widest = max(face + 8, names.map(\.width).max()!)
    var a = (area.width - 32 - widest) / 2
    var b = (area.height - 24 - face - 4 - Ring.gap - nameHeight) / 2
    if names.count <= 6 { a = min(a, b); b = a }  // up to six a circle, from then on an oval as tall as the screen allows
    guard a > 0, b > 0 else { return nil }
    let total = 2 * b + face + 4 + Ring.gap + nameHeight
    let centre = CGPoint(x: area.width / 2, y: (area.height - 8 - total) / 2 + b + face / 2 + 4)

    // Evenly along the oval's length: walk it in small steps from the top.
    let steps = 720
    let path = (0...steps).map { i -> CGPoint in
        let t = -CGFloat.pi / 2 + 2 * .pi * CGFloat(i) / CGFloat(steps)
        return CGPoint(x: centre.x + a * cos(t), y: centre.y + b * sin(t))
    }
    var length: [CGFloat] = [0]
    for i in 1...steps { length.append(length[i - 1] + hypot(path[i].x - path[i - 1].x, path[i].y - path[i - 1].y)) }
    let seats = names.indices.map { i in path[length.firstIndex { $0 >= length[steps] * CGFloat(i) / CGFloat(names.count) - 0.001 }!] }

    let all = zip(seats, names).map { (at: $0, r: face / 2, name: $1) } + [(at: centre, r: Ring.meFace / 2, name: you)]
    let boxes = all.map { CGRect(x: $0.at.x - $0.name.width / 2, y: $0.at.y + $0.r + Ring.gap, width: $0.name.width, height: $0.name.height) }
    func covers(_ box: CGRect, _ c: CGPoint, _ r: CGFloat) -> Bool {
        hypot(c.x - min(max(c.x, box.minX), box.maxX), c.y - min(max(c.y, box.minY), box.maxY)) < r + 2
    }
    let inside = CGRect(origin: .zero, size: area)
    for i in all.indices {
        let p = all[i]
        guard inside.contains(boxes[i]), inside.contains(CGRect(x: p.at.x - p.r, y: p.at.y - p.r, width: 2 * p.r, height: 2 * p.r)) else { return nil }
        for j in all.indices where j > i {
            let q = all[j]
            if hypot(p.at.x - q.at.x, p.at.y - q.at.y) < p.r + q.r + 4 || boxes[i].intersects(boxes[j])
                || covers(boxes[i], q.at, q.r) || covers(boxes[j], p.at, p.r) { return nil }
        }
    }
    return Ring(face: face, me: centre, seats: seats, line: CGRect(x: centre.x - a, y: centre.y - b, width: 2 * a, height: 2 * b))
}

/// The wall of faces: flush with the 24pt margins, every other column 34pt lower, 22pt between rows.
nonisolated struct Wall {
    let face: CGFloat
    let centres: [CGPoint]
    let height: CGFloat

    static func face(width: CGFloat, columns: Int) -> CGFloat {
        columns == 3 ? min(98, (width - 48 - 32) / 3) : min(148, (width - 48 - 24) / 2)
    }

    init(nameHeights: [CGFloat], width: CGFloat, columns: Int) {
        let face = Wall.face(width: width, columns: columns)
        let step = (width - 48 - face) / CGFloat(columns - 1)
        var centres: [CGPoint] = [], top: CGFloat = 18, bottom: CGFloat = 0
        for start in stride(from: 0, to: nameHeights.count, by: columns) {
            let row = start..<min(start + columns, nameHeights.count)
            let height = face + 8 + row.map { nameHeights[$0] }.max()!
            for i in row {
                let drop: CGFloat = (i - start) % 2 == 1 ? 34 : 0
                centres.append(CGPoint(x: 24 + face / 2 + CGFloat(i - start) * step, y: top + drop + face / 2))
                bottom = max(bottom, top + drop + height)
            }
            top += height + 22
        }
        (self.face, self.centres, self.height) = (face, centres, bottom + 40)
    }
}

/// The one move: the last time it was a ring, and now it is a wall because of how many there are. Once ever.
nonisolated func playsTheMove(lastRing: [Int]?, count: Int, moved: Bool) -> Bool { lastRing != nil && !moved && count > 12 }

/// Your circle, pushed from the three faces in the header: by first name, with no number.
struct CirclePage: View {
    let circle: Circle
    @Binding var size: Int
    let open: (Person) -> Void
    /// Standing on the ring until the one move lets them go.
    @State private var held: [Person]?
    /// The move has begun: everyone heads for the wall.
    @State private var gone = false
    /// Counts the moves set off, for the names to go and come by.
    @State private var departures = 0
    /// The faces have arrived.
    @State private var here = false
    @State private var move: Task<Void, Never>?
    /// A new one swaps the whole layout at once: a tap during the move, and the Reduce Motion crossfade.
    @State private var generation = 0
    @State private var area = CGSize.zero
    @ScaledMetric(relativeTo: .subheadline) private var ringName = 14
    @ScaledMetric(relativeTo: .callout) private var wallName = 16
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.reducedMotion) private var reduced

    static var startSize: Int {
        #if DEBUG
        let n = UserDefaults.standard.integer(forKey: "demoCircle")
        if n > 0 { return n }
        #endif
        return 6
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Your circle").font(.headline24).tracking(-0.24).foregroundStyle(.text1)
                .padding(.horizontal, 24).padding(.top, 52).frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(.rect)
                .accessibilityAddTraits(.isHeader).accessibilityIdentifier("circle.title")
                // shortcut: the mock has six people, so a long press tries other sizes, in Release too; goes when real circles arrive.
                .onLongPressGesture { step() }
            GeometryReader { geo in
                content(geo.size)
                    .onAppear { area = geo.size; appear(geo.size) }
                    .onChange(of: geo.size) { area = geo.size }
                    .onChange(of: size) { remember(geo.size) }
                    .onChange(of: typeSize) { remember(geo.size) }
            }
        }
        .background(Color.surface2.ignoresSafeArea())
        .overlay(alignment: .topLeading) { BackButton() }
        .toolbar(.hidden, for: .navigationBar)
        .onDisappear { if held != nil { finish() } }
    }

    private func textSize(_ name: String, _ points: CGFloat) -> CGSize {
        let font = UIFont.systemFont(ofSize: points, weight: .semibold)
        let width = (name as NSString).size(withAttributes: [.font: font]).width
        return CGSize(width: ceil(width) + 8, height: ceil(font.lineHeight))
    }

    private func ring(_ people: [Person], _ area: CGSize) -> Ring? {
        circleRing(names: people.map { textSize($0.name, ringName) }, you: textSize("You", ringName), area: area, largeText: typeSize.isAccessibilitySize)
    }

    private func content(_ area: CGSize) -> some View {
        let members = circle.members(size)
        let columns = typeSize >= .xxxLarge ? 2 : 3
        let faceWidth = Wall.face(width: area.width, columns: columns)
        let nameWidth = faceWidth + (columns == 3 ? 16 : 24)
        // A first name of two parts may wrap; one word shrinks a little before it is cut.
        let lines = members.map { $0.name.contains { $0 == " " || $0 == "-" } ? 2 : 1 }
        let heights = zip(members, lines).map { p, most in
            let s = textSize(p.name, wallName)
            return s.height * (s.width > nameWidth ? CGFloat(most) : 1)
        }
        let wall = Wall(nameHeights: heights, width: area.width, columns: columns)
        let start = held.flatMap { ring($0, area) }
        let now = held != nil ? (gone ? nil : start) : ring(members, area)
        let seated = held ?? members
        let moving = held != nil
        return ScrollView {
            ZStack(alignment: .topLeading) {
                if let around = now ?? start {
                    SwiftUI.Ellipse().stroke(Color.surface4, lineWidth: 1)
                        .frame(width: around.line.width, height: around.line.height)
                        .position(x: around.line.midX, y: around.line.midY)
                        .opacity(now != nil && here ? 1 : 0)
                        .animation(.easeOut(duration: 0.3), value: here)
                        .animation(reduced ? nil : .easeOut(duration: 0.6), value: gone)
                        .accessibilityHidden(true)
                    person(circle.me, at: around.me, face: Ring.meFace, points: ringName, width: textSize("You", ringName).width, height: textSize("You", ringName).height, lines: 1, onRing: true, order: 0, of: members.count, lands: 0)
                        .opacity(now != nil ? 1 : 0)
                        .animation(reduced ? nil : .easeOut(duration: 0.3), value: gone)
                        .accessibilitySortPriority(500)
                }
                ForEach(Array(members.enumerated()), id: \.element.id) { i, p in
                    let seat = now == nil ? nil : seated.firstIndex(of: p)
                    let newcomer = held.map { !$0.contains(p) } ?? false
                    let text = textSize(p.name, ringName)
                    let leaves = 0.7 * Double(i) / Double(max(members.count - 1, 1))
                    person(p, at: seat.map { now!.seats[$0] } ?? wall.centres[i], face: seat == nil ? wall.face : now!.face,
                           points: seat == nil ? wallName : ringName, width: seat == nil ? nameWidth : text.width, height: seat == nil ? heights[i] : text.height,
                           lines: seat == nil ? lines[i] : 1, onRing: seat != nil, order: i, of: members.count, lands: leaves)
                        .opacity(now != nil && seat == nil ? 0 : 1)
                        // People leave in order of name; whoever is new fades in once they are under way.
                        .animation(reduced ? nil : .bloom.delay(newcomer ? 0.7 : leaves), value: gone)
                        .accessibilitySortPriority(Double(400 - i))
                        .zIndex(Double(members.count - i))  // who has landed covers who still waits, never the other way
                }
            }
            .frame(width: area.width, height: now != nil ? area.height : wall.height, alignment: .topLeading)
            .accessibilityElement(children: .contain)
            .id(generation)
            .transition(.opacity)
        }
        .scrollDisabled(now != nil || moving)
        .overlay(alignment: .top) {  // the wall goes out softly under the title, not on a hard edge; the first row starts below it
            if now == nil && !moving {
                LinearGradient(colors: [.surface2, .surface2.opacity(0)], startPoint: .top, endPoint: .bottom)
                    .frame(height: 18).allowsHitTesting(false).accessibilityHidden(true)
            }
        }
        .overlay {
            if moving { Color.clear.contentShape(.rect).onTapGesture(perform: finish).accessibilityHidden(true) }
        }
    }

    /// A face with its name, one button.
    private func person(_ p: Person, at: CGPoint, face: CGFloat, points: CGFloat, width: CGFloat, height: CGFloat, lines: Int, onRing: Bool, order: Int, of count: Int, lands: Double) -> some View {
        // Drawn once and scaled, so an initial keeps its share of the face, whatever the text size, while it grows.
        let drawn: CGFloat = 80
        return Button { open(p) } label: {
            VStack(spacing: onRing ? Ring.gap : 8) {
                Avatar(person: p, size: drawn, scales: false).dynamicTypeSize(.large).scaleEffect(face / drawn).frame(width: face, height: face)
                    .background { SwiftUI.Circle().fill(.surface2).padding(onRing ? -4 : 0) }  // the ring's line passes behind
                Text(p.name).font(.system(size: points, weight: .semibold)).foregroundStyle(.text1)
                    .lineLimit(lines).minimumScaleFactor(0.75).multilineTextAlignment(.center)
                    .padding(.horizontal, 2).background(.surface2)  // names stand on the ground, never crossed by the line
                    .frame(width: width, height: height, alignment: .top)
                    // No name in flight: it would show from under a face, or its ground would cut into one.
                    .keyframeAnimator(initialValue: 1.0, trigger: departures) { name, shown in name.opacity(shown) } keyframes: { _ in
                        LinearKeyframe(0, duration: 0.1)
                        LinearKeyframe(0, duration: lands + 0.2)
                        LinearKeyframe(1, duration: 0.2)
                    }
            }
            .contentShape(.rect)
        }
        .buttonStyle(PressStyle())
        .accessibilityLabel(p.name)
        .accessibilityHint(p == circle.me ? "Opens your page" : "Opens their page")
        .accessibilityIdentifier("circle.\(p.id)")
        // They arrive by name, all within about 400ms; under Reduce Motion by a fade alone.
        .scaleEffect(here || reduced ? 1 : 0.55)
        .opacity(here ? 1 : 0)
        .animation(reduced ? .easeOut(duration: 0.25) : .bloomScale.delay(0.12 * Double(order) / Double(max(count - 1, 1))), value: here)
        .position(x: at.x, y: at.y + ((onRing ? Ring.gap : 8) + height) / 2)
    }

    private func appear(_ area: CGSize) {
        let members = circle.members(size)
        let last = UserDefaults.standard.array(forKey: "circleRing") as? [Int]
        if held == nil, ring(members, area) == nil, playsTheMove(lastRing: last, count: members.count, moved: UserDefaults.standard.bool(forKey: "circleMoved")) {
            let before = members.filter { last!.contains($0.id) }
            if ring(before, area) != nil {
                // Onto the ring at once: otherwise they are seen flying there from the wall.
                var now = Transaction()
                now.disablesAnimations = true
                withTransaction(now) { play(from: before) }
            }
        }
        Task { here = true }  // a turn later, so their arrival has its own animation
        remember(area)
    }

    /// The layout last shown: who stood on the ring, or nothing after a wall.
    private func remember(_ area: CGSize) {
        let members = circle.members(size)
        if ring(members, area) != nil { UserDefaults.standard.set(members.map(\.id), forKey: "circleRing") }
        else { UserDefaults.standard.removeObject(forKey: "circleRing") }
    }

    private func play(from before: [Person]) {
        move?.cancel()
        (held, gone) = (before, false)
        move = Task {
            try? await Task.sleep(for: .milliseconds(600))  // the push ends and the ring is seen
            guard !Task.isCancelled else { return }
            if reduced { withAnimation(.easeInOut(duration: 0.4)) { gone = true; generation += 1 } } else { (gone, departures) = (true, departures + 1) }
            UserDefaults.standard.set(true, forKey: "circleMoved")
            try? await Task.sleep(for: .milliseconds(1200))
            guard !Task.isCancelled else { return }
            (held, gone) = (nil, false)
        }
    }

    /// A tap during the move puts everyone in their place at once.
    private func finish() {
        move?.cancel()
        UserDefaults.standard.set(true, forKey: "circleMoved")
        var now = Transaction()
        now.disablesAnimations = true
        withTransaction(now) { (held, gone, generation) = (nil, false, generation + 1) }
    }

    /// Prototype only: 6, 9, 12, 13, 40, 100 and round again; from 12 to 13 the move plays every time.
    private func step() {
        let next = [6, 9, 12, 13, 40, 100].first { $0 > size } ?? 6
        let twelve = circle.members(size)
        move?.cancel()
        if size == 12, next == 13, ring(twelve, area) != nil {
            play(from: twelve)
            size = next
        } else {
            (held, gone) = (nil, false)
            withAnimation(reduced ? nil : .bloom) { size = next }
        }
    }
}

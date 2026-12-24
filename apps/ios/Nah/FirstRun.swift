import PhotosUI
import SwiftUI

/// From the invitation to the photo, one question at a time (DESIGN.md, The first run). The feed lies underneath;
/// `arrive` hands it the profile and where the face stands.
struct FirstRun: View {
    @State var profile: Profile
    /// The face has left for the rail: the one here is gone.
    let travelling: Bool
    let arrive: (Profile, CGRect) -> Void
    /// Run again from Edit: the way back to the feed, from the invitation.
    var close: (() -> Void)? = nil
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// Done: nothing that comes late, such as a photo still loading, is kept any more.
    @State private var over = false

    private var store: ProfileStore { close == nil ? ProfileStore() : ProfileStore().again }

    var body: some View {
        ZStack {
            Color.surface2.ignoresSafeArea()
            screen.id(profile.step).transition(.opacity)
        }
        .overlay(alignment: .topTrailing) {
            if let close, profile.step == .invited {
                Button(action: close) {
                    Image(systemName: "xmark").font(.system(size: 16, weight: .semibold)).foregroundStyle(.text1)
                        .frame(width: 44, height: 44).contentShape(.circle)
                }
                .buttonStyle(PressStyle()).padding(.trailing, 10)
                .accessibilityLabel("Close").accessibilityIdentifier("first.close")
            }
        }
        // Every answer is kept as it is typed, so leaving halfway loses nothing.
        .onChange(of: profile) { old, new in
            guard !over else { return }
            store.save(new)
            if old.face != new.face || old.header != new.header { store.savePictures(new) }
        }
        .accessibilityElement(children: .contain).accessibilityAddTraits(travelling ? [] : .isModal)
    }

    private func go(_ step: Step) {
        withAnimation(.easeInOut(duration: 0.25)) { profile.step = step }
    }

    private var back: (() -> Void)? { profile.step.back.map { step in { go(step) } } }

    @ViewBuilder private var screen: some View {
        switch profile.step {
        case .invited: InvitedScreen { go(.name) }
        case .name, .gender, .pronouns, .orientation:
            AboutYou(step: profile.step, profile: $profile, back: back) { go(Step(rawValue: profile.step.rawValue + 1)!) }
        case .beat: SlowBeat(name: profile.name) { go(.question) }
        case .question, .done:
            RealQuestion(words: $profile.words) {
                profile.at = .now
                go(.photo)
            }
        case .photo:
            PhotoQuestion(name: profile.name, face: $profile.face, travelling: travelling) { from in
                var done = profile
                done.step = .done  // kept before anything moves: ended mid-arrival, it does not start again
                over = true
                // Run again, your profile is replaced only now.
                if close == nil { store.save(done) } else { ProfileStore().replace(with: done) }
                arrive(done, from)
            }
        }
    }
}

/// One of the four questions about you, as the first run asks it and as Edit opens it, without its button there.
struct AboutYou: View {
    let step: Step
    @Binding var profile: Profile
    var back: (() -> Void)?
    var button = true
    let done: () -> Void

    private static let circleOnly = "Only your circle sees this, on your page. You can change or remove it at any time."

    var body: some View {
        switch step {
        case .name: NameQuestion(name: $profile.name, back: back, button: button, done: done)
        case .gender:
            ChoiceQuestion(question: "How would you describe your gender?", hint: Self.circleOnly,
                           choices: ["Woman", "Man", "Non-binary"], answer: $profile.gender, back: back, button: button) {
                if button { profile.suggestPronouns() }  // in Edit every row is its own
                done()
            }
        case .pronouns:
            ChoiceQuestion(question: "Which pronouns should people use for you?",
                           hint: !button || suggestedPronouns(for: profile.gender) == nil ? Self.circleOnly : "We suggested one from your answer. Change it if it isn't right.",
                           choices: ["she/her", "he/him", "they/them"],
                           answer: Binding(get: { profile.pronouns }, set: {
                               if button || $0 != profile.pronouns { profile.ownPronouns = true }  // Edit: the same again is no change
                               profile.pronouns = $0
                           }), back: back, button: button, done: done)
        default:
            ChoiceQuestion(question: "And your sexuality?", hint: Self.circleOnly,
                           choices: ["Straight", "Gay", "Lesbian", "Bisexual", "Pansexual", "Asexual", "Queer"], answer: $profile.orientation, back: back, button: button, done: done)
        }
    }
}

/// Every screen's shape: the question's first line 74pt under the status bar, then the hint, the answer and the button, 24pt apart.
/// When that no longer fits, at large text sizes, the screen scrolls and the button stays above the keyboard.
struct QuestionScreen<Content: View, Buttons: View>: View {
    let question: String
    var hint: String?
    var back: (() -> Void)?
    /// The text of a field at the foot of the answer, while it is open: it is kept above the pinned button.
    var follow: String?
    /// Given the height left under the heading for an answer that scrolls itself.
    @ViewBuilder let answer: (_ room: CGFloat) -> Content
    @ViewBuilder let buttons: Buttons
    @State private var headHeight: CGFloat = 100
    @State private var columnHeight: CGFloat = 200
    @State private var buttonsHeight: CGFloat = 48
    @State private var risen = false
    @State private var position = ScrollPosition()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AccessibilityFocusState private var focused: Bool
    @ScaledMetric(relativeTo: .title) private var line = 34

    var body: some View {
        GeometryReader { area in
            let height = area.size.height - 44  // under the back control's row
            let pinned = columnHeight + buttonsHeight + 62 > height
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    VStack(alignment: .leading, spacing: 24) {
                        VStack(alignment: .leading, spacing: 24) {
                            Text(question).font(.custom("Nunito-Bold", size: 28, relativeTo: .title)).tracking(-0.28)
                                .lineHeight(.exact(points: line)).foregroundStyle(.text1)
                                .fixedSize(horizontal: false, vertical: true)
                                .accessibilityAddTraits(.isHeader).accessibilityFocused($focused)
                                .offset(y: risen || reduceMotion ? 0 : 8)
                            if let hint {
                                Text(hint).font(.marker).foregroundStyle(.text2).fixedSize(horizontal: false, vertical: true)
                            }
                        }
                        .onGeometryChange(for: CGFloat.self, of: { $0.size.height }, action: { headHeight = $0 })
                        answer(height - headHeight - buttonsHeight - 86)
                    }
                    .onGeometryChange(for: CGFloat.self, of: { $0.size.height }, action: { columnHeight = $0 })
                    if !pinned { measuredButtons }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 32).padding(.top, 30).padding(.bottom, 8)
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollPosition($position)
            .onChange(of: [columnHeight, buttonsHeight, height, CGFloat(follow?.count ?? -1)]) {  // height: the keyboard came
                if follow != nil { position.scrollTo(edge: .bottom) }
            }
            .safeAreaInset(edge: .top, spacing: 0) {
                HStack {
                    if let back { BackButton(action: back) }
                    Spacer()
                }
                .frame(height: 44).background(.surface2)
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if pinned {
                    measuredButtons.frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 32).padding(.vertical, 8).background(.surface2)
                }
            }
        }
        .onAppear { withAnimation(.easeOut(duration: 0.25)) { risen = true } }
        .task {
            try? await Task.sleep(for: .milliseconds(400))  // once the last screen has gone
            focused = true
        }
    }

    private var measuredButtons: some View {
        VStack(alignment: .leading, spacing: 12) { buttons }
            .onGeometryChange(for: CGFloat.self, of: { $0.size.height }, action: { if $0 > 0 { buttonsHeight = $0 } })
            .transition(.opacity)
    }
}

/// The primary button of a question, there only once there is an answer.
private struct GoOn: View {
    var title = "Continue"
    var glyph = "arrow.right"
    var ready = true
    let action: () -> Void

    var body: some View {
        VStack {
            if ready {
                Button(action: action) { Text(title).font(.label).foregroundStyle(.text1) }
                    .buttonStyle(PrimaryStyle(glyph: glyph)).accessibilityIdentifier("first.go").transition(.opacity)
            }
        }
        .animation(.easeOut(duration: 0.2), value: ready)
    }
}

private struct InvitedScreen: View {
    let done: () -> Void

    var body: some View {
        QuestionScreen(question: "Someone invited you to Nah?") { _ in
            Text("A private home for the people closest to you. You will see who it was as soon as you join.")
                .font(.bodyLine).lineSpacing(5).foregroundStyle(.text2).fixedSize(horizontal: false, vertical: true)
        } buttons: {
            GoOn(title: "Join", action: done)
        }
    }
}

/// One line on a 1.5pt line, stopping at `limit` characters without a counter.
private struct LineField: View {
    @Binding var text: String
    let limit: Int
    let label: String
    var hint = ""
    var submitLabel = SubmitLabel.continue
    var submit: () -> Void = {}
    @FocusState private var focused: Bool

    var body: some View {
        VStack(spacing: 8) {
            TextField("", text: $text)
                .font(.title2).foregroundStyle(.text1).tint(.pomegranate).focused($focused)
                .submitLabel(submitLabel).onSubmit(submit).textInputAutocapitalization(.words)
                .accessibilityLabel(label).accessibilityHint(hint).accessibilityIdentifier("first.field")
            Rectangle().fill(.text1).frame(height: 1.5)
        }
        .onChange(of: text) { if text.count > limit { text = String(text.prefix(limit)) } }
        .onAppear { focused = true }
    }
}

/// Takes your present name and gives back a new one.
struct NameQuestion: View {
    @Binding var name: String
    var back: (() -> Void)?
    var button = true
    let done: () -> Void
    private static let hint = "Only your circle sees it. You can change it later."
    private var ready: Bool { !name.trimmed.isEmpty }

    private func take() {
        name = name.taken(ProfileLimit.name)
        done()
    }

    var body: some View {
        QuestionScreen(question: "What do the people closest to you call you?", back: back) { _ in
            VStack(alignment: .leading, spacing: 8) {
                LineField(text: $name, limit: ProfileLimit.name, label: "Your name", hint: Self.hint, submitLabel: button ? .continue : .done) { if ready { take() } }
                    .textContentType(.givenName)
                Text(Self.hint).font(.marker).foregroundStyle(.text2).fixedSize(horizontal: false, vertical: true).accessibilityHidden(true)
            }
        } buttons: {
            if button { GoOn(ready: ready, action: take) }
        }
    }
}

/// Gender, pronouns or sexuality: takes the present answer and gives back a new one.
struct ChoiceQuestion: View {
    let question: String
    let hint: String
    let choices: [String]
    @Binding var answer: Answer?
    var back: (() -> Void)?
    var button = true
    let done: () -> Void

    private var own: String? { if case .own(let s) = answer { s } else { nil } }

    var body: some View {
        QuestionScreen(question: question, hint: hint, back: back, follow: own) { _ in
            VStack(alignment: .leading, spacing: 16) {
                FlowLayout(spacing: 8) {
                    ForEach(choices, id: \.self) { choice in
                        Chip(title: choice, on: answer == .chosen(choice)) { answer = .chosen(choice) }
                    }
                    Chip(title: "In my own words", on: own != nil) { if own == nil { answer = .own("") } }
                    Chip(title: "Rather not tell", on: answer == .declined) { answer = .declined }
                }
                .accessibilityElement(children: .contain).accessibilityLabel(hint)
                if own != nil {
                    LineField(text: Binding(get: { own ?? "" }, set: { if own != nil { answer = .own($0) } }), limit: ProfileLimit.ownWords, label: "In your own words", submitLabel: button ? .continue : .done) {
                        if answer?.isGiven == true { finish() }
                    }
                    .textInputAutocapitalization(.never)
                }
            }
        } buttons: {
            if button { GoOn(ready: answer?.isGiven == true, action: finish) }
        }
    }

    private func finish() {
        if let own { answer = .own(own.taken(ProfileLimit.ownWords)) }
        done()
    }
}

/// One sentence alone, slowly. No button, no skip, no way back: it moves on by itself.
private struct SlowBeat: View {
    let name: String
    let done: () -> Void
    @State private var shown = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AccessibilityFocusState private var focused: Bool

    var body: some View {
        let words = "Hey \(name), great to have you here."
        ScrollView {
            Text(words).font(.custom("Nunito-Bold", size: 30, relativeTo: .title)).tracking(-0.3).foregroundStyle(.text1)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 32)
                .containerRelativeFrame(.vertical, alignment: .center) { height, _ in height }
                .opacity(shown || reduceMotion ? 1 : 0)
                .accessibilityAddTraits(.isHeader).accessibilityFocused($focused)
        }
        .scrollDisabled(true)
        .task {
            withAnimation(.easeIn(duration: 3.5)) { shown = true }
            AccessibilityNotification.Announcement(words).post()
            focused = true
            try? await Task.sleep(for: .seconds(5))
            if !Task.isCancelled { done() }
        }
    }
}

/// The one real question; what you write is your first moment. Long words scroll in the field, above the keyboard.
private struct RealQuestion: View {
    @Binding var words: String
    let done: () -> Void
    @FocusState private var focused: Bool
    @ScaledMetric(relativeTo: .body) private var line = 25

    var body: some View {
        let question = "What do you want to share with the ones closest to you right now?"
        QuestionScreen(question: question) { room in
            TextField("", text: $words, axis: .vertical)
                // No extra line spacing: a field that grows leaves no room for it and cuts into the first line.
                .font(.moment).foregroundStyle(.text1).tint(.pomegranate).focused($focused)
                .lineLimit(max(2, Int(room / line)))
                .accessibilityLabel("Your first moment").accessibilityHint(question).accessibilityIdentifier("first.words")
                .onChange(of: words) { if words.count > ProfileLimit.words { words = String(words.prefix(ProfileLimit.words)) } }
                .onAppear { focused = true }
        } buttons: {
            GoOn(title: "Share", ready: !words.trimmed.isEmpty) {
                words = words.taken(ProfileLimit.words)
                done()
            }
        }
    }
}

/// A face at any size, drawn large and scaled, so your initial is the same picture on the photo screen, on its way and on the rail.
struct Face: View {
    let person: Person
    let size: CGFloat

    var body: some View {
        Group {
            if let picture = person.picture {
                Image(uiImage: picture).resizable().scaledToFill()
            } else {
                Text(person.ownName.prefix(1)).font(.system(size: 63, weight: .semibold)).foregroundStyle(.ink)
                    .frame(width: 160, height: 160).background(.pomegranateLight)
                    .scaleEffect(size / 160)
            }
        }
        .frame(width: size, height: size).clipShape(.circle)
    }
}

/// A photo, if you like. `done` is told where the circle stands.
private struct PhotoQuestion: View {
    let name: String
    @Binding var face: UIImage?
    let travelling: Bool
    let done: (CGRect) -> Void
    @State private var picking = false
    @State private var picked: PhotosPickerItem?  // nil again once loaded, so it says whether a photo is on its way
    @State private var failed = false
    @State private var left = false
    @State private var frame = CGRect.zero

    var body: some View {
        QuestionScreen(question: "A photo, so they see it's you?", hint: "Only your circle sees it. You can add or change it later.") { _ in
            VStack(alignment: .leading, spacing: 12) {
                Face(person: Person(id: 0, name: name, picture: face), size: 160)
                    .opacity(travelling ? 0 : 1).animation(nil, value: travelling)
                    .onGeometryChange(for: CGRect.self, of: { $0.frame(in: .global) }, action: { frame = $0 })
                    .overlay {
                        if picked != nil {
                            ProgressView().frame(width: 44, height: 44).background(.surface1, in: .circle).accessibilityLabel("Loading photo")
                        }
                    }
                    .accessibilityElement(children: .ignore).accessibilityLabel(face == nil ? "Your initial" : "Your photo")
                    .accessibilityAddTraits(.isImage).accessibilityIdentifier("first.face")
                if failed {
                    Text("That photo did not load.").font(.marker).foregroundStyle(.text2).accessibilityIdentifier("first.photo.failed")
                }
            }
        } buttons: {
            if face == nil {
                Button(action: choose) { Text("Choose a photo").font(.label).foregroundStyle(.text1) }
                    .buttonStyle(PrimaryStyle(glyph: "camera")).accessibilityIdentifier("first.photo.choose")
                Button(action: leave) { Text("Not now").font(.label).foregroundStyle(.text1) }
                    .buttonStyle(GhostStyle()).accessibilityIdentifier("first.photo.skip")
            } else {
                Button(action: leave) { Text("Use this one").font(.label).foregroundStyle(.text1) }
                    .buttonStyle(PrimaryStyle(glyph: "checkmark")).accessibilityIdentifier("first.photo.use")
                Button(action: choose) { Text("Choose another").font(.label).foregroundStyle(.text1) }
                    .buttonStyle(GhostStyle()).accessibilityIdentifier("first.photo.another")
            }
        }
        .photosPicker(isPresented: $picking, selection: $picked, matching: .images)
        // A later pick cancels the one still loading.
        .task(id: picked) {
            guard let item = picked else { return }
            failed = false
            var data: Data?
            #if DEBUG
            if UserDefaults.standard.string(forKey: "demoPick") == "late" {  // loads just after you have given up on it
                while !left, !Task.isCancelled { try? await Task.sleep(for: .milliseconds(20)) }
                try? await Task.sleep(for: .milliseconds(100))
                data = UIImage(named: "face-maya")?.jpegData(compressionQuality: 1)
            }
            #endif
            if data == nil { data = try? await item.loadTransferable(type: Data.self) }
            var image: UIImage?
            if let data { image = await UIImage.picked(data) }
            guard !Task.isCancelled else { return }
            if let image { face = image.fitted(ProfileLimit.face, square: true) }  // shown centred in the circle
            else { failed = true; AccessibilityNotification.Announcement("That photo did not load.").post() }
            picked = nil
        }
        #if DEBUG
        .task {  // `-demoArrive YES`: goes on by itself after two seconds, for films
            guard UserDefaults.standard.bool(forKey: "demoArrive") else { return }
            try? await Task.sleep(for: .seconds(3))
            leave()
        }
        #endif
    }

    private func leave() {
        left = true
        picked = nil  // cancels a photo still loading
        done(frame)
    }

    private func choose() {
        #if DEBUG
        // The system picker cannot be driven: `-demoFace face-maya` is the chosen photo, `-demoPick broken` a pick that will not load.
        if let demo = UserDefaults.standard.string(forKey: "demoFace") { face = UIImage(named: demo)?.fitted(ProfileLimit.face, square: true); return }
        if UserDefaults.standard.string(forKey: "demoPick") != nil { picked = PhotosPickerItem(itemIdentifier: "broken"); return }
        #endif
        picking = true
    }
}

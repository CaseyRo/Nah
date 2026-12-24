import PhotosUI
import SwiftUI

/// Edit your page (DESIGN.md): everything you told Nah? about yourself. It works on a copy, and nothing outside changes before "Done".
struct EditPage: View {
    let done: (Profile) -> Void
    let close: () -> Void
    let again: () -> Void
    @State private var original: Profile
    @State private var draft: Profile
    /// The question that is open.
    @State private var path: [Step] = []
    /// The draft as it was when the question opened.
    @State private var before: Profile
    /// What "Discard" goes on to; nil while nothing is asked.
    @State private var asking: (() -> Void)?
    @State private var faceBusy = false
    @State private var headerBusy = false
    /// The last pick for either picture did not load.
    @State private var failed = false
    @State private var atTop = true
    @AccessibilityFocusState private var questionFocused: Bool

    init(profile: Profile, done: @escaping (Profile) -> Void, close: @escaping () -> Void, again: @escaping () -> Void) {
        (self.done, self.close, self.again) = (done, close, again)
        _original = State(initialValue: profile)
        _draft = State(initialValue: profile)
        _before = State(initialValue: profile)
    }

    private var busy: Bool { faceBusy || headerBusy }

    /// Goes on at once, or asks first when something changed.
    private func leave(_ go: @escaping () -> Void) {
        if draft == original { go() } else { asking = go }
    }

    var body: some View {
        NavigationStack(path: $path) {
            form
                .toolbar(.hidden, for: .navigationBar)
                .background(EdgeSwipeBack())
                // A full screen has no swipe down of its own.
                .background(DismissGuard(armed: path.isEmpty && asking == nil && !busy && atTop, reach: 260) { leave(close) })
                .navigationDestination(for: Step.self) { step in
                    AboutYou(step: step, profile: $draft, back: { path = [] }, button: false) { path = [] }
                        .background(Color.surface2.ignoresSafeArea())
                        .toolbar(.hidden, for: .navigationBar)
                }
        }
        .onChange(of: path) {
            if path.isEmpty { draft = draft.settled(from: before) } else { before = draft }
        }
    }

    private var form: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                pictures
                row("Name", draft.name, .name)
                line
                row("Gender", said(draft.gender), .gender)
                line
                row("Pronouns", said(draft.pronouns), .pronouns)
                line
                row("Sexuality", said(draft.orientation), .orientation)
                Text("Only your circle sees this.").font(.marker).foregroundStyle(.text2)
                    .fixedSize(horizontal: false, vertical: true).padding(.top, 24)
                // shortcut: for trying the first run, goes with the prototype.
                Button { leave(again) } label: {
                    Text("See the first run again").font(.label).foregroundStyle(.text2).frame(minHeight: 44).contentShape(.rect)
                }
                .buttonStyle(PressStyle()).padding(.top, 48).accessibilityIdentifier("edit.again")
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 24).padding(.top, 16).padding(.bottom, 24)
        }
        .scrollBounceBehavior(.basedOnSize)
        .onScrollGeometryChange(for: Bool.self, of: { $0.contentOffset.y + $0.contentInsets.top < 1 }, action: { atTop = $1 })
        .safeAreaInset(edge: .top, spacing: 0) { bar }
        .safeAreaInset(edge: .bottom, spacing: 0) { if let go = asking { question(go) } }
        .background(Color.surface2.ignoresSafeArea())
        .accessibilityAction(.escape) { leave(close) }
    }

    private var bar: some View {
        ZStack {
            Text("Your page").font(.label).foregroundStyle(.text1).accessibilityAddTraits(.isHeader)
            HStack {
                barButton("Cancel", id: "edit.cancel") { leave(close) }
                Spacer()
                barButton("Done", id: "edit.done") { if draft == original { close() } else { done(draft) } }.disabled(busy)
            }
        }
        .padding(.horizontal, 24).frame(minHeight: 44)
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)  // three words share one line
        .background(Color.surface2)
    }

    private func barButton(_ word: String, id: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(word).font(.label).foregroundStyle(busy && id == "edit.done" ? Color.text3 : .text1).frame(minWidth: 44, minHeight: 44).contentShape(.rect)
        }
        .buttonStyle(PressStyle()).accessibilityIdentifier(id)
    }

    /// The header photo's strip, and your face over its lower left edge; each is changed by tapping it.
    private var pictures: some View {
        VStack(alignment: .leading, spacing: 0) {
            PictureMenu(image: $draft.header, busy: $headerBusy, failed: $failed, name: draft.header == nil ? "Add a header photo" : "Header photo", id: "edit.header", demo: "demoPhoto",
                        fitted: { $0.fitted(ProfileLimit.header) }) {
                Color.surface3.frame(height: 150)
                    .overlay { if let header = draft.header { Image(uiImage: header).resizable().scaledToFill() } }
                    .clipShape(.rect(cornerRadius: 8))
                    .overlay { RoundedRectangle(cornerRadius: 8).strokeBorder(draft.header == nil ? Color.surface4 : .photoEdge, lineWidth: draft.header == nil ? 1 : 0.5) }
                    .overlay(alignment: .bottomTrailing) {
                        Text(draft.header == nil ? "Add a header photo" : "Header photo").font(.label).foregroundStyle(.text1)
                            .padding(.horizontal, 14).frame(minHeight: 32).background(.surface1, in: .capsule)
                            .dynamicTypeSize(...DynamicTypeSize.accessibility1)  // the strip does not grow
                            .padding(10)
                    }
                    .contentShape(.rect)
            }
            PictureMenu(image: $draft.face, busy: $faceBusy, failed: $failed, name: draft.face == nil ? "Your initial" : "Your photo", id: "edit.face", demo: "demoFace",
                        fitted: { $0.fitted(ProfileLimit.face, square: true) }) {
                Face(person: Person(id: 0, name: draft.name, picture: draft.face), size: 80)
                    .padding(4).background(.surface2, in: .circle).contentShape(.circle)
            }
            .padding(.top, -44).padding(.leading, 20)
            // Under the face, which would cover it under the strip.
            if failed {
                Text("That photo did not load.").font(.marker).foregroundStyle(.text2)
                    .fixedSize(horizontal: false, vertical: true).padding(.top, 8).accessibilityIdentifier("edit.failed")
            }
        }
        .padding(.bottom, 24)
    }

    private var line: some View { Rectangle().fill(.surface4).frame(height: 1) }

    private func said(_ answer: Answer?) -> String { answer.map { $0.shown ?? "Rather not tell" } ?? "Not said yet" }

    private func row(_ label: String, _ answer: String, _ step: Step) -> some View {
        Button { path = [step] } label: {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(label).font(.nahCaption).foregroundStyle(.text2)
                    Text(answer).font(.moment).foregroundStyle(.text1)
                }
                .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
                Image(systemName: "chevron.right").font(.system(size: 14, weight: .semibold)).foregroundStyle(.text2)
            }
            .padding(.vertical, 6).frame(minHeight: 56).contentShape(.rect)
        }
        .buttonStyle(PressStyle())
        .accessibilityElement(children: .ignore).accessibilityLabel("\(label), \(answer)").accessibilityAddTraits(.isButton)
        .accessibilityIdentifier("edit.row.\(label)")
    }

    private func question(_ go: @escaping () -> Void) -> some View {
        Question(yes: "Discard", yesID: "edit.discard", onYes: { asking = nil; go() }, no: "Keep editing", noID: "edit.keep", onNo: { asking = nil }) {
            Text("Discard your changes?").font(.marker).foregroundStyle(.text2).accessibilityFocused($questionFocused)
        }
        .padding(.horizontal, 20).padding(.vertical, 12)
        .background(.surface1)
        .task { questionFocused = true }
    }
}

/// A picture of yours, and the small menu it opens. `fitted` is what is kept of a picked photo.
private struct PictureMenu<Label: View>: View {
    @Binding var image: UIImage?
    /// The picker is up or a photo is on its way.
    @Binding var busy: Bool
    @Binding var failed: Bool
    let name: String
    let id: String
    /// DEBUG: the launch argument that stands in for the picker.
    let demo: String
    let fitted: (UIImage) -> UIImage
    @ViewBuilder let label: Label
    @State private var picking = false
    @State private var picked: PhotosPickerItem?  // nil again once loaded, so it says whether a photo is on its way

    var body: some View {
        Menu {
            Button("Choose a photo", systemImage: "photo", action: choose)
            if image != nil { Button("Remove", systemImage: "trash", role: .destructive) { picked = nil; failed = false; image = nil } }
        } label: {
            label
        }
        .buttonStyle(PressStyle())
        .accessibilityLabel(name).accessibilityIdentifier(id)
        .overlay {
            if picked != nil {
                ProgressView().frame(width: 44, height: 44).background(.surface1, in: .circle)
                    .allowsHitTesting(false).accessibilityLabel("Loading photo")
            }
        }
        .photosPicker(isPresented: $picking, selection: $picked, matching: .images)
        .onChange(of: picking || picked != nil) { busy = $1 }
        // A later pick cancels the one still loading.
        .task(id: picked) {
            guard let item = picked else { return }
            failed = false
            let data = try? await item.loadTransferable(type: Data.self)
            var loaded: UIImage?
            if let data { loaded = await UIImage.picked(data) }
            guard !Task.isCancelled else { return }
            if let loaded { image = fitted(loaded) }
            else { failed = true; AccessibilityNotification.Announcement("That photo did not load.").post() }
            picked = nil
        }
    }

    private func choose() {
        #if DEBUG
        // As in the composer and the first run: `-demoPhoto YES` and `-demoFace face-maya` are the chosen photos, `-demoPick broken` one that will not load.
        if UserDefaults.standard.string(forKey: "demoPick") != nil { picked = PhotosPickerItem(itemIdentifier: "broken"); return }
        if let value = UserDefaults.standard.string(forKey: demo), let photo = UIImage(named: demo == "demoFace" ? value : "photo-pier") { image = fitted(photo); return }
        #endif
        picking = true
    }
}

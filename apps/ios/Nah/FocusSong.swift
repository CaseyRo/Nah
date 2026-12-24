import SwiftUI

enum MusicService: String, CaseIterable, Identifiable {
    case apple = "Apple Music", spotify = "Spotify", youtube = "YouTube Music", tidal = "Tidal", deezer = "Deezer"
    var id: String { rawValue }

    /// Apple Music opens the song itself; the others only know a search for it.
    func link(title: String, artist: String, apple trackView: URL?) -> URL? {
        let q = "\(title) \(artist)".addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? ""
        switch self {
        case .apple: return trackView ?? URL(string: "https://music.apple.com/search?term=\(q)")
        case .spotify: return URL(string: "https://open.spotify.com/search/\(q)")
        case .youtube: return URL(string: "https://music.youtube.com/search?q=\(q)")
        case .tidal: return URL(string: "https://tidal.com/search?q=\(q)")
        case .deezer: return URL(string: "https://www.deezer.com/search/\(q)")
        }
    }
}

/// The primary button: a 48pt Pomegranate circle with a white glyph and its label beside it (no text on Pomegranate).
/// Disabled it is a Surface 5 circle with a Text 3 glyph; `fill` swaps in the Destructive circle.
struct PrimaryStyle: ButtonStyle {
    var glyph = "arrow.up.right"
    var fill = Color.pomegranate
    var pressed = Color.pomegranateHover
    /// The composer's Post: word first, so the circle sits in the trailing corner under the thumb.
    var labelFirst = false
    @Environment(\.isEnabled) private var enabled

    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 12) {
            if labelFirst { configuration.label }
            Image(systemName: glyph).font(.system(size: 20, weight: .semibold)).foregroundStyle(enabled ? Color.onPomegranate : .text3)
                .frame(width: 48, height: 48)
                .background(enabled ? (configuration.isPressed ? pressed : fill) : .surface5, in: .circle)
            if !labelFirst { configuration.label }
        }
        .contentShape(.rect)  // the gap between circle and label is part of the button
        .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

/// The ghost button: a Surface 1 pill with a Surface 4 border (it sits on Surface 1 here), Surface 2 while pressed.
struct GhostStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .padding(.horizontal, 20).frame(minHeight: 48)
            .background(configuration.isPressed ? Color.surface2 : .surface1, in: .capsule)
            .overlay { Capsule().strokeBorder(Color.surface4, lineWidth: 1) }
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

/// The two actions at the foot of a song: a Surface 1 pill of a given width, 56pt high, with a Surface 4 edge.
struct PillStyle: ButtonStyle {
    let width: CGFloat

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .padding(.horizontal, 8).padding(.vertical, 8)
            .frame(width: width).frame(minHeight: 56)
            .background(configuration.isPressed ? Color.surface2 : .surface1, in: .capsule)
            .overlay { Capsule().strokeBorder(Color.surface4, lineWidth: 1) }
            .contentShape(.capsule)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

/// The pause/play disc of focus: 56pt Surface 3, a Text 1 glyph.
struct PlayDisc: View {
    let playing: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: playing ? "pause.fill" : "play.fill").font(.system(size: 20)).foregroundStyle(.text1)
                .frame(width: 56, height: 56).background(.surface3, in: .circle)
        }
        .buttonStyle(PressStyle()).accessibilityLabel(playing ? "Pause" : "Play").accessibilityIdentifier("focus.disc")
    }
}

/// A song in focus: its cover in the upper half; in the lower a 30 second preview and two actions, React and the reader's own service.
struct SongFocus: View {
    let moment: Moment
    let title: String, artist: String, art: String
    @AppStorage("musicService") private var chosen = ""
    @State private var player = FocusPlayer()
    @State private var asking = false
    @State private var links: SongLinks?
    @Environment(Reacting.self) private var reacting
    @Environment(\.reducedMotion) private var reduced
    @Environment(\.focusMine) private var mine
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.openURL) private var openURL

    init(moment: Moment, title: String, artist: String, art: String) {
        (self.moment, self.title, self.artist, self.art) = (moment, title, artist, art)
        _links = State(initialValue: moment.song ?? SongLinks.find(cover: art))
    }

    private var service: MusicService { MusicService(rawValue: chosen) ?? .apple }
    private var hasPreview: Bool { links?.previewUrl != nil && !player.failed }

    var body: some View {
        GeometryReader { safe in
            // Halves of the whole screen, edges included.
            let half = (safe.size.height + safe.safeAreaInsets.top + safe.safeAreaInsets.bottom) / 2
            VStack(spacing: 0) {
                cover.frame(height: half)
                lower(width: safe.size.width, foot: safe.safeAreaInsets.bottom + 16).frame(height: half)
            }
            .modifier(LeaveFromTop())
            .ignoresSafeArea()
        }
        .mediaStatusBar(backing: .surface2)
        .accessibilityElement(children: .contain).accessibilityLabel("Song, \(title) by \(artist)").accessibilityIdentifier("focus")
        .confirmationDialog("Where do you listen?", isPresented: $asking, titleVisibility: .visible) {
            ForEach(MusicService.allCases) { s in Button(s.rawValue) { chosen = s.rawValue; open(s) } }
        }
        .task { await player.run(url: links?.previewUrl, fallback: 30, autoplay: true) }
        .onChange(of: scenePhase) { if scenePhase != .active { player.pause() } }
    }

    /// The whole screen width from the very top edge, behind the status bar and Dynamic Island.
    private var cover: some View {
        Color.clear.overlay { SongCover(art: art, picture: moment.picture).font(.system(size: 64)) }.clipped()
            .accessibilityHidden(true)
            // An element of its own: the filled image reaches past the screen's sides.
            .overlay { Color.clear.contentShape(.rect).accessibilityElement().accessibilityLabel("Cover of \(title)").accessibilityAddTraits(.isImage) }  // the audit reads the lettering on a big cover
    }

    @ViewBuilder private func lower(width: CGFloat, foot: CGFloat) -> some View {
        if typeSize.isAccessibilitySize {
            ScrollView {
                VStack(spacing: 0) {
                    sample(waveform: true)
                    actions(width: width).padding(.bottom, foot)
                }
            }
            .scrollBounceBehavior(.basedOnSize)
        } else {
            VStack(spacing: 0) {
                // In the middle of the room; the waveform gives way first, then it scrolls.
                ViewThatFits(in: .vertical) {
                    sample(waveform: true)
                    sample(waveform: false)
                    ScrollView { sample(waveform: false) }
                }
                .frame(maxHeight: .infinity)
                actions(width: width).padding(.bottom, foot)
            }
        }
    }

    private func sample(waveform: Bool) -> some View {
        VStack(spacing: 0) {
            Text(title).font(.momentTitle).foregroundStyle(.text1).multilineTextAlignment(.center)
            Text(artist).font(.subheadline).foregroundStyle(.text2).multilineTextAlignment(.center).padding(.top, 4)
            if hasPreview {
                if waveform {
                    Waveform(seed: moment.id, bar: 3, height: 56, played: player.played(whole: reduced), playing: player.playing)
                        .frame(width: 292).padding(.top, 16).accessibilityHidden(true)
                }
                HStack {
                    Text(clipTime(Int(player.elapsed))).foregroundStyle(.text1).accessibilityIdentifier("focus.elapsed")
                    Spacer()
                    Text("a 30 second sample").foregroundStyle(.text2)
                }
                .font(.nahCaption).frame(maxWidth: typeSize.isAccessibilitySize ? .infinity : 292).padding(.top, 8)
                PlayDisc(playing: player.playing, action: player.toggle).padding(.top, 12)
            }
        }
        .padding(.horizontal, 24).padding(.vertical, 12)
    }

    /// The same width and height: the reaction (on your own song, who reacted) and the way to your service.
    private func actions(width: CGFloat) -> some View {
        let stacked = typeSize.isAccessibilitySize, both = width - 48
        let each = stacked || (mine && moment.reactions.isEmpty) ? both : (both - 12) / 2
        let layout = stacked ? AnyLayout(VStackLayout(spacing: 12)) : AnyLayout(HStackLayout(spacing: 12))
        return layout {
            if !mine {
                ReactionButton(id: moment.id, motion: !reduced, wide: (each, both))
            } else if !moment.reactions.isEmpty {
                ReactorList(moment: moment, ground: .surface1, pill: each)
            }
            Button { if chosen.isEmpty { asking = true } else { open(service) } } label: {
                HStack(spacing: 8) {
                    Image(systemName: "arrow.up.right").font(.system(size: 15, weight: .semibold)).foregroundStyle(.onPomegranate)
                        .frame(width: 32, height: 32).background(.pomegranate, in: .circle)
                    Text(service.rawValue).font(.label).foregroundStyle(.text1).lineLimit(stacked ? nil : 1).minimumScaleFactor(0.7)
                }
            }
            .buttonStyle(PillStyle(width: each))
            .contentShape(.contextMenuPreview, .capsule)
            .contextMenu {
                Picker("Where do you listen?", selection: $chosen) {
                    ForEach(MusicService.allCases) { Text($0.rawValue).tag($0.rawValue) }
                }
                .pickerStyle(.inline)
            }
            .accessibilityHidden(!stacked && reacting.open == moment.id)  // side by side it is under the open row, VoiceOver would still find it by touch
            .accessibilityLabel("Listen in \(service.rawValue)").accessibilityIdentifier("focus.listen")
            .accessibilityActions {
                ForEach(MusicService.allCases) { s in Button("Use \(s.rawValue)") { chosen = s.rawValue } }
            }
        }
        .padding(.horizontal, 24)
    }

    private func open(_ s: MusicService) {
        #if DEBUG
        if UserDefaults.standard.bool(forKey: "noLinks") { return }  // the UI test does not leave the app
        #endif
        if let url = s.link(title: title, artist: artist, apple: links?.trackViewUrl) { openURL(url) }
    }
}

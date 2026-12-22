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

/// A song in focus: its cover, a 30 second preview, and the one action to the reader's own service.
struct SongFocus: View {
    let moment: Moment
    let title: String, artist: String, art: String
    @AppStorage("musicService") private var chosen = ""
    @State private var player = FocusPlayer()
    @State private var asking = false
    @State private var openAfter = true
    @State private var links: SongLinks?
    @Environment(\.reducedMotion) private var reduced
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.openURL) private var openURL

    init(moment: Moment, title: String, artist: String, art: String) {
        (self.moment, self.title, self.artist, self.art) = (moment, title, artist, art)
        _links = State(initialValue: moment.song ?? SongLinks.find(cover: art))
    }

    private var service: MusicService { MusicService(rawValue: chosen) ?? .apple }
    private var hasPreview: Bool { links?.previewUrl != nil && !player.failed }

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                // The whole screen width from the very top edge, behind the status bar and Dynamic Island.
                Color.clear.aspectRatio(1, contentMode: .fit).overlay { SongCover(art: art, picture: moment.picture).font(.system(size: 64)) }.clipped()
                    .accessibilityElement().accessibilityLabel("Cover of \(title)").accessibilityAddTraits(.isImage)  // the audit reads the lettering on a big cover
                VStack(spacing: 0) {
                Text(title).font(.momentTitle).foregroundStyle(.text1).multilineTextAlignment(.center).padding(.top, 24)
                Text(artist).font(.subheadline).foregroundStyle(.text2).padding(.top, 4)
                if hasPreview {
                    Waveform(seed: moment.id, bar: 3, height: 56, played: player.played(whole: reduced), playing: player.playing)
                        .frame(width: 292).padding(.top, 28).accessibilityHidden(true)
                    HStack {
                        Text(clipTime(Int(player.elapsed))).foregroundStyle(.text1).accessibilityIdentifier("focus.elapsed")
                        Spacer()
                        Text("a 30 second sample").foregroundStyle(.text2)
                    }
                    .font(.nahCaption).frame(width: 292).padding(.top, 8)
                    PlayDisc(playing: player.playing, action: player.toggle).padding(.top, 16)
                }
                Button { listen() } label: { Text("Listen in \(service.rawValue)").font(.label).foregroundStyle(.text1) }
                    .buttonStyle(PrimaryStyle()).padding(.top, 28).accessibilityIdentifier("focus.listen")
                if !chosen.isEmpty {
                    Button { openAfter = false; asking = true } label: {
                        Text("Change").font(.label).foregroundStyle(.text2).padding(.vertical, 12).contentShape(.rect)
                    }
                    .buttonStyle(PressStyle()).padding(.vertical, -4)
                }
                    FocusReactions(moment: moment).padding(.top, 20)
                }
                .padding(.horizontal, 24).padding(.bottom, 24)
            }
        }
        .scrollBounceBehavior(.basedOnSize)
        .modifier(LeaveFromTop())
        .ignoresSafeArea(.container, edges: .top)
        .scrollEdgeEffectHidden(true, for: .top)  // the system's edge snaps; the status bar's own backing fades
        .mediaStatusBar(backing: .surface2)
        .accessibilityElement(children: .contain).accessibilityLabel("Song, \(title) by \(artist)").accessibilityIdentifier("focus")
        .confirmationDialog("Where do you listen?", isPresented: $asking, titleVisibility: .visible) {
            ForEach(MusicService.allCases) { s in Button(s.rawValue) { choose(s) } }
        }
        .task { await player.run(url: links?.previewUrl, fallback: 30, autoplay: true) }
        .onChange(of: scenePhase) { if scenePhase != .active { player.pause() } }
    }

    private func listen() {
        if chosen.isEmpty { openAfter = true; asking = true } else { open(service) }
    }

    private func choose(_ s: MusicService) {
        chosen = s.rawValue
        if openAfter { open(s) }
    }

    private func open(_ s: MusicService) {
        #if DEBUG
        if UserDefaults.standard.bool(forKey: "noLinks") { return }  // the UI test does not leave the app
        #endif
        if let url = s.link(title: title, artist: artist, apple: links?.trackViewUrl) { openURL(url) }
    }
}

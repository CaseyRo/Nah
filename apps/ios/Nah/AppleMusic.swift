import MediaPlayer

/// The one song Apple Music can offer a song composer: what is playing, or else what was played last.
nonisolated struct NowSong: Sendable {
    var song: SongLinks
    let storeID: String?
    let playing: Bool
    var label: String { playing ? "Playing in Apple Music" : "Last played in Apple Music" }

    /// Nil for a track with no name. Store ids "" and "0" mean the track is not Apple's to look up.
    init?(title: String?, artist: String?, art: UIImage?, storeID: String?, playing: Bool) {
        guard let title, !title.isEmpty else { return nil }
        song = SongLinks(title: title, artist: artist ?? "", album: "", previewUrl: nil, trackViewUrl: nil, cover: AppleMusic.cover, art: art)
        self.storeID = storeID == "" || storeID == "0" ? nil : storeID
        self.playing = playing
    }
}

/// Waits for `task`, cancelling it after `cap` so that the wait ends.
func settle(_ task: Task<Void, Never>, within cap: Duration) async {
    let timer = Task { try await Task.sleep(for: cap); task.cancel() }
    await task.value
    timer.cancel()
}

/// Reads the system's Music player, or else every song's play date to find the last one played, and keeps only the one song offered
/// (NSAppleMusicUsageDescription says so).
/// The simulator has no Apple Music: `-demoMusic playing|changes|played|ask|refused|none` (DEBUG) stands in for it.
enum AppleMusic {
    nonisolated static let cover = "apple-music"
    enum Access { case ask, allowed, refused }

    static var access: Access {
        if let demo { return demo == "ask" ? .ask : demo == "refused" ? .refused : .allowed }
        return switch MPMediaLibrary.authorizationStatus() {
        case .notDetermined: .ask
        case .authorized: .allowed
        default: .refused
        }
    }

    /// The async form: the system answers on a background queue, where a main-actor callback kills the app.
    static func request() async -> Bool {
        if demo != nil { return true }
        return await MPMediaLibrary.requestAuthorization() == .authorized
    }

    static func current() async -> NowSong? {
        if let demo {
            guard demo != "none" else { return nil }
            demoReads += 1
            return NowSong(title: demo == "changes" && demoReads > 1 ? "Changes" : "Heroes", artist: "David Bowie", art: UIImage(named: "photo-pier"),
                           storeID: UserDefaults.standard.string(forKey: "demoStoreID"), playing: demo != "played")
        }
        let player = MPMusicPlayerController.systemMusicPlayer
        if let item = player.nowPlayingItem { return song(item, playing: player.playbackState == .playing) }
        return await lastPlayed()
    }

    /// `changes`: another song is playing from the second read on.
    private static var demoReads = 0
    private static var demo: String? {
        #if DEBUG
        UserDefaults.standard.string(forKey: "demoMusic")
        #else
        nil
        #endif
    }

    /// MediaPlayer cannot ask for the latest one, so each song's play date is compared, off the main thread, and one song kept.
    @concurrent nonisolated private static func lastPlayed() async -> NowSong? {
        let latest = MPMediaQuery.songs().items?.max { ($0.lastPlayedDate ?? .distantPast) < ($1.lastPlayedDate ?? .distantPast) }
        guard let latest, latest.lastPlayedDate != nil else { return nil }
        return song(latest, playing: false)
    }

    nonisolated private static func song(_ item: MPMediaItem, playing: Bool) -> NowSong? {
        NowSong(title: item.title, artist: item.artist, art: item.artwork?.image(at: CGSize(width: 1200, height: 1200)),
                storeID: item.playbackStoreID, playing: playing)
    }

    /// The preview and Apple Music link for a store id, from the same iTunes API `fetch-songs.sh` asks. Nil when there is no answer.
    static func lookUp(_ storeID: String, for song: SongLinks) async -> SongLinks? {
        #if DEBUG
        // `-demoStoreID slow`: an answer that takes a while, as on a bad connection.
        if demo != nil, storeID == "slow" {
            try? await Task.sleep(for: .seconds(1.8))
            var found = song
            found.previewUrl = Bundle.main.url(forResource: "voice-sam", withExtension: "m4a")
            return found
        }
        #endif
        var url = URLComponents(string: "https://itunes.apple.com/lookup")!
        url.queryItems = [URLQueryItem(name: "id", value: storeID), URLQueryItem(name: "country", value: Locale.current.region?.identifier ?? "US")]
        guard let (data, _) = try? await URLSession.shared.data(from: url.url!) else { return nil }
        return links(data, onto: song)
    }

    nonisolated static func links(_ data: Data, onto song: SongLinks) -> SongLinks? {
        struct Found: Decodable {
            struct Hit: Decodable { let previewUrl: URL?, trackViewUrl: URL? }
            let results: [Hit]
        }
        guard let hit = (try? JSONDecoder().decode(Found.self, from: data))?.results.first else { return nil }
        var song = song
        (song.previewUrl, song.trackViewUrl) = (hit.previewUrl, hit.trackViewUrl)
        return song
    }
}

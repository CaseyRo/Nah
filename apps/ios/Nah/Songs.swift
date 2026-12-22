import SwiftUI

/// What `fetch-songs.sh` found for a song: its preview and Apple Music links. Read from Songs.json when a person opens a song,
/// never at launch; nil when the file is missing (focus then offers no preview).
nonisolated struct SongLinks: Decodable, Identifiable, Sendable {
    let title: String
    let artist: String
    let album: String
    var previewUrl: URL?
    var trackViewUrl: URL?
    let cover: String
    /// The artwork Apple Music gave; a bundled song's cover is the asset named `cover`.
    var art: UIImage? = nil

    private enum CodingKeys: String, CodingKey { case title, artist, album, previewUrl, trackViewUrl, cover }

    var id: String { cover }

    static func all() -> [SongLinks] {
        guard let url = Bundle.main.url(forResource: "Songs", withExtension: "json"),
              let data = try? Data(contentsOf: url) else { return [] }
        return (try? JSONDecoder().decode([SongLinks].self, from: data)) ?? []
    }

    static func find(cover: String) -> SongLinks? { all().first { $0.cover == cover } }
}

/// A song's cover: the bundled asset, the artwork Apple Music gave, or a note when it gave none.
struct SongCover: View {
    let art: String
    var picture: UIImage? = nil

    var body: some View {
        if art == AppleMusic.cover, picture == nil {
            Color.surface3.overlay { Image(systemName: "music.note").foregroundStyle(.text2) }
        } else {
            (picture.map { Image(uiImage: $0) } ?? Image(art)).resizable().scaledToFill()
        }
    }
}

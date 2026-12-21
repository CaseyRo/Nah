import Foundation

/// What `fetch-songs.sh` found for a song: its preview and Apple Music links. Read from Songs.json when a person opens a song,
/// never at launch; nil when the file is missing (focus then offers no preview).
struct SongLinks: Decodable, Identifiable {
    let title: String
    let artist: String
    let album: String
    let previewUrl: URL?
    let trackViewUrl: URL?
    let cover: String

    var id: String { cover }

    static func all() -> [SongLinks] {
        guard let url = Bundle.main.url(forResource: "Songs", withExtension: "json"),
              let data = try? Data(contentsOf: url) else { return [] }
        return (try? JSONDecoder().decode([SongLinks].self, from: data)) ?? []
    }

    static func find(cover: String) -> SongLinks? { all().first { $0.cover == cover } }
}

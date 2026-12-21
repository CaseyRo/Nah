import Foundation

/// What `fetch-songs.sh` found for a song: its preview and Apple Music links. Read from Songs.json when a person opens a song,
/// never at launch; nil when the file is missing (focus then offers no preview).
struct SongLinks: Decodable {
    let title: String
    let album: String
    let previewUrl: URL?
    let trackViewUrl: URL?
    let cover: String

    static func find(cover: String) -> SongLinks? {
        guard let url = Bundle.main.url(forResource: "Songs", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let all = try? JSONDecoder().decode([SongLinks].self, from: data) else { return nil }
        return all.first { $0.cover == cover }
    }
}

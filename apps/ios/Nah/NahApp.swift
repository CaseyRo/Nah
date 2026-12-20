import SwiftUI

@main
struct NahApp: App {
    var body: some Scene {
        WindowGroup { FeedView(circle: .mocked(now: .now)) }
    }
}

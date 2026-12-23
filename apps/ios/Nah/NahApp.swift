import SwiftUI

@main
struct NahApp: App {
    @UIApplicationDelegateAdaptor private var delegate: AppDelegate

    var body: some Scene {
        WindowGroup { FeedView(circle: .mocked(now: .now).sized(CirclePage.startSize)) }
    }
}

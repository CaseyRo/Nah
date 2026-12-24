import SwiftUI

@main
struct NahApp: App {
    @UIApplicationDelegateAdaptor private var delegate: AppDelegate

    /// Read once: the profile, or the first run still to be gone through.
    private let you = ProfileStore().launch()

    private var feed: FeedView {
        let circle = Circle.mocked(now: .now).sized(CirclePage.startSize)
        return FeedView(circle: you.profile.map { circle.with($0) } ?? circle, firstRun: you.firstRun)
    }

    var body: some Scene {
        WindowGroup { feed }
    }
}

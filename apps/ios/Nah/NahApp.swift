import SwiftUI

@main
struct NahApp: App {
    @UIApplicationDelegateAdaptor private var delegate: AppDelegate

    var body: some Scene {
        WindowGroup { Root() }
    }
}

/// Reads the profile when the window first appears, not as the app is made: iOS can prewarm that on a locked phone,
/// where the protected file cannot be read.
private struct Root: View {
    private struct You { let profile, firstRun: Profile? }
    @State private var you: You?

    var body: some View {
        Group {
            if let you {
                let circle = Circle.mocked(now: .now).sized(CirclePage.startSize)
                FeedView(circle: you.profile.map { circle.with($0) } ?? circle, you: you.profile, firstRun: you.firstRun)
            } else {
                Color.surface2.ignoresSafeArea().onAppear(perform: read)
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.protectedDataDidBecomeAvailableNotification)) { _ in read() }
    }

    private func read() {
        let store = ProfileStore()
        // Unreadable for another reason than the lock: go on, or nothing would ever show.
        guard you == nil, UIApplication.shared.isProtectedDataAvailable || !store.unreadable else { return }
        let read = store.launch()
        you = You(profile: read.profile, firstRun: read.firstRun)
    }
}

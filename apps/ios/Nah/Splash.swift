import Network
import SwiftUI

/// The opening screen, on a fresh start of the app only: the ground and the wordmark, about two seconds, then the feed.
/// This is what lies over the hidden feed meanwhile; the wordmark itself is the header's, enlarged, so it can glide home.
/// Under Reduce Motion it is drawn here instead and crossfades.
struct Splash: View {
    static let scale: CGFloat = 2.2
    let reduced: Bool
    let done: () -> Void
    @State private var offline = false

    #if DEBUG
    /// UI tests and recordings: `-noSplash YES` starts on the feed, `-splashSeconds 30` keeps the screen up, `-demoOffline YES` has no connection.
    static let skipped = UserDefaults.standard.bool(forKey: "noSplash")
    private let seconds = UserDefaults.standard.object(forKey: "splashSeconds") == nil ? 1.5 : UserDefaults.standard.double(forKey: "splashSeconds")
    private let demoOffline = UserDefaults.standard.bool(forKey: "demoOffline")
    #else
    static let skipped = false
    private let seconds = 1.5
    private let demoOffline = false
    #endif

    var body: some View {
        ZStack {
            Color.clear.contentShape(Rectangle()).onTapGesture(perform: done)
            if reduced { Wordmark().dynamicTypeSize(...DynamicTypeSize.xxxLarge).scaleEffect(Self.scale) }
            if offline || demoOffline {
                Text("No connection. You can still read.").font(.marker).foregroundStyle(.text2)
                    .multilineTextAlignment(.center).padding(.horizontal, 32)
                    .offset(y: 64).allowsHitTesting(false)
            }
        }
        .ignoresSafeArea()
        .task {
            try? await Task.sleep(for: .seconds(seconds))
            if !Task.isCancelled { done() }
        }
        // Only reads the phone's own view of its connection: nothing is requested.
        .task { for await path in NWPathMonitor() { offline = path.status != .satisfied } }
    }
}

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
            // Drawn only under Reduce Motion; otherwise it just gives the line the wordmark's height to hang from, unseen and unread.
            ZStack {
                if reduced { Wordmark(zoom: Self.scale) } else {
                    // The header's wordmark is behind this modal screen, so its name is said here.
                    Wordmark(zoom: Self.scale).hidden()
                        .overlay { Color.clear.accessibilityElement().accessibilityLabel("Nah?").accessibilityAddTraits(.isImage) }
                }
            }
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
            .frame(maxWidth: .infinity)
                .overlay(alignment: .bottom) {
                    // Hung from a zero-height strip on the wordmark's lower edge, so a wrapped line only grows downwards.
                    Color.clear.frame(height: 0).overlay(alignment: .top) {
                        if offline || demoOffline {
                            Text("No connection. You can still read.").font(.marker).foregroundStyle(.text2)
                                .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true).padding(.horizontal, 32).padding(.top, 16)
                        }
                    }
                }
                .allowsHitTesting(false)
        }
        .ignoresSafeArea()
        .accessibilityElement(children: .contain).accessibilityAddTraits(.isModal)
        .task {
            try? await Task.sleep(for: .seconds(seconds))
            if !Task.isCancelled { done() }
        }
        // Only reads the phone's own view of its connection: nothing is requested.
        .task { for await path in NWPathMonitor() { offline = path.status != .satisfied } }
    }
}

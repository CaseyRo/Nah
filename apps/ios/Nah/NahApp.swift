import SwiftUI
import CoreText

@main
struct NahApp: App {
    init() {
        // Registered in code, not through an Info.plist array.
        if let url = Bundle.main.url(forResource: "Nunito", withExtension: "ttf") {
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
    }

    var body: some Scene {
        WindowGroup { FeedView(circle: .mocked(now: .now)) }
    }
}

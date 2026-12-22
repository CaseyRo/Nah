#if DEBUG
import UIKit

/// UI tests: `-axDump <path>` writes the labels VoiceOver can reach, in order, a line each. XCUITest itself lists hidden elements
/// and ignores `.isModal`, so it cannot tell. The simulator lets the app write where the test runner reads.
enum AXDump {
    static func run() async {
        guard let path = UserDefaults.standard.string(forKey: "axDump") else { return }
        while !Task.isCancelled {
            var out: [String] = []
            for case let scene as UIWindowScene in UIApplication.shared.connectedScenes {
                for window in scene.windows where !window.isHidden { walk(window, &out) }
            }
            try? out.joined(separator: "\n").write(toFile: path, atomically: true, encoding: .utf8)
            try? await Task.sleep(for: .milliseconds(300))
        }
    }

    private static func walk(_ o: NSObject, _ out: inout [String]) {
        if o.accessibilityElementsHidden { return }
        if let v = o as? UIView, v.isHidden || v.alpha == 0 { return }
        if o.isAccessibilityElement { out.append(o.accessibilityLabel ?? ""); return }
        var kids = o.accessibilityElements as? [NSObject] ?? []
        let count = o.accessibilityElementCount()
        if kids.isEmpty, count != NSNotFound, count > 0 { kids = (0..<count).compactMap { o.accessibilityElement(at: $0) as? NSObject } }
        if kids.isEmpty, let v = o as? UIView { kids = v.subviews }
        if let modal = kids.last(where: \.accessibilityViewIsModal) { kids = [modal] }
        for kid in kids { walk(kid, &out) }
    }
}
#endif

import SwiftUI
import UIKit

/// The app is portrait; only a landscape photo in focus lets the interface turn.
enum Orientation {
    private(set) static var mask = UIInterfaceOrientationMask.portrait

    static func allow(_ new: UIInterfaceOrientationMask, turnTo: UIInterfaceOrientationMask? = nil) {
        mask = new
        for case let scene as UIWindowScene in UIApplication.shared.connectedScenes {
            var controller = scene.keyWindow?.rootViewController
            while let c = controller { c.setNeedsUpdateOfSupportedInterfaceOrientations(); controller = c.presentedViewController }
            if let turnTo { scene.requestGeometryUpdate(.iOS(interfaceOrientations: turnTo)) }
        }
    }
}

final class AppDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication, configurationForConnecting session: UISceneSession, options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        let configuration = UISceneConfiguration(name: nil, sessionRole: session.role)
        configuration.delegateClass = SceneDelegate.self
        return configuration
    }
}

final class SceneDelegate: NSObject, UIWindowSceneDelegate {
    func supportedInterfaceOrientations(for windowScene: UIWindowScene) -> UIInterfaceOrientationMask { Orientation.mask }
}

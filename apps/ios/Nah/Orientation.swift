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

/// Reports the interface going from landscape back to portrait, as it starts and once it has finished animating.
/// Only a turn someone made: the phone was held sideways, or the app asked for portrait. A photo turned with its button goes
/// upright by itself after Notification Centre or Home; that turn is the system's, and what was open stays open.
struct TurnedBack: UIViewControllerRepresentable {
    let starts: () -> Void, ended: () -> Void

    func makeUIViewController(context: Context) -> Controller { Controller() }
    func updateUIViewController(_ controller: Controller, context: Context) { (controller.starts, controller.ended) = (starts, ended) }

    final class Controller: UIViewController {
        var starts = {}, ended = {}
        private var held = false

        override func viewDidLoad() {
            super.viewDidLoad()
            NotificationCenter.default.addObserver(self, selector: #selector(turned), name: UIDevice.orientationDidChangeNotification, object: nil)
            turned()
        }

        @objc private func turned() { if UIDevice.current.orientation.isLandscape { held = true } }

        override func viewWillTransition(to size: CGSize, with coordinator: any UIViewControllerTransitionCoordinator) {
            super.viewWillTransition(to: size, with: coordinator)
            guard view.window?.windowScene?.activationState == .foregroundActive,
                  view.bounds.width > view.bounds.height, size.width < size.height,
                  held || Orientation.mask == .portrait else { return }
            starts()
            coordinator.animate(alongsideTransition: nil) { _ in self.ended() }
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

import UIKit

final class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?

    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options connectionOptions: UIScene.ConnectionOptions) {
        guard let windowScene = scene as? UIWindowScene else { return }
        let storyboard = UIStoryboard(name: "Main", bundle: nil)
        guard let navigation = storyboard.instantiateInitialViewController() as? RootNavigationController else { return }
        navigation.context = AppContext()
        let window = UIWindow(windowScene: windowScene)
        window.rootViewController = navigation
        window.overrideUserInterfaceStyle = .light
        self.window = window
        window.makeKeyAndVisible()
        if let url = connectionOptions.urlContexts.first?.url {
            (navigation.viewControllers.first as? RootViewController)?.open(url)
        }
    }

    func sceneDidBecomeActive(_ scene: UIScene) {
        root?.refreshCredits()
    }

    func scene(_ scene: UIScene, openURLContexts URLContexts: Set<UIOpenURLContext>) {
        guard let url = URLContexts.first?.url else { return }
        root?.open(url)
    }

    private var root: RootViewController? {
        (window?.rootViewController as? RootNavigationController)?.viewControllers.first as? RootViewController
    }
}

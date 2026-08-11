import UIKit

final class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?
    private var migrationPromptGate = MigrationPresentationGate()

    func scene(
        _ scene: UIScene,
        willConnectTo session: UISceneSession,
        options connectionOptions: UIScene.ConnectionOptions
    ) {
        guard let windowScene = scene as? UIWindowScene else { return }
        let window = UIWindow(windowScene: windowScene)
        window.rootViewController = RootViewController()
        window.tintColor = Theme.accent
        self.window = window
        window.makeKeyAndVisible()
    }

    func sceneDidBecomeActive(_ scene: UIScene) {
        guard let presenter = window?.rootViewController else { return }

        DispatchQueue.main.async { [weak self, weak presenter] in
            guard let self, let presenter else { return }
            self.presentMigrationPromptIfNeeded(enabled: AppStoreMigrationPrompt.isEnabled) {
                AppStoreMigrationPrompt.present(from: presenter) { url, completion in
                    UIApplication.shared.open(
                        url,
                        options: [:],
                        completionHandler: completion
                    )
                }
            }
        }
    }

    func sceneDidEnterBackground(_ scene: UIScene) {
        // Refresh the maintenance booking whenever the user leaves.
        BackgroundMaintenance.schedule()
    }

    func presentMigrationPromptIfNeeded(enabled: Bool, present: () -> Void) {
        guard migrationPromptGate.claim(enabled: enabled) else { return }
        present()
    }
}

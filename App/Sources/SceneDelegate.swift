import UIKit

final class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?
    private var migrationPromptGate = MigrationPresentationGate()
    private var hasPendingAppStoreOpen = false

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

        queueAppStoreOpenIfNeeded(
            urls: connectionOptions.urlContexts.map(\.url),
            enabled: AppStoreMigrationPrompt.isEnabled
        )
    }

    func sceneDidBecomeActive(_ scene: UIScene) {
        if openPendingAppStoreIfNeeded(openURL: openURL) { return }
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

    func scene(_ scene: UIScene, openURLContexts URLContexts: Set<UIOpenURLContext>) {
        guard queueAppStoreOpenIfNeeded(
            urls: URLContexts.map(\.url),
            enabled: AppStoreMigrationPrompt.isEnabled
        ) else { return }

        DispatchQueue.main.async { [weak self, weak scene] in
            guard let self, scene?.activationState == .foregroundActive else { return }
            self.openPendingAppStoreIfNeeded(openURL: self.openURL)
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

    @discardableResult
    func queueAppStoreOpenIfNeeded(urls: [URL], enabled: Bool) -> Bool {
        guard enabled, urls.contains(where: AppStoreMigrationPrompt.isHandoffURL) else {
            return false
        }
        _ = migrationPromptGate.claim(enabled: true)
        hasPendingAppStoreOpen = true
        return true
    }

    @discardableResult
    func openPendingAppStoreIfNeeded(openURL: AppStoreMigrationPrompt.OpenURL) -> Bool {
        guard hasPendingAppStoreOpen else { return false }
        hasPendingAppStoreOpen = false
        openURL(AppStoreMigrationPrompt.productURL) { _ in }
        return true
    }

    private func openURL(_ url: URL, completion: @escaping (Bool) -> Void) {
        UIApplication.shared.open(
            url,
            options: [:],
            completionHandler: completion
        )
    }
}

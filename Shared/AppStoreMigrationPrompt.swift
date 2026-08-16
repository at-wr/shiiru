import UIKit

enum AppStoreMigrationPrompt {

    typealias OpenURL = (URL, @escaping (Bool) -> Void) -> Void

    static let productURL = URL(
        string: "https://apps.apple.com/app/id6791303906"
    )!
    static let handoffURL = URL(string: "shiiru://app-store")!

    #if SHIIRU_TESTFLIGHT_MIGRATION
    static let isEnabled = true
    #else
    static let isEnabled = false
    #endif

    static func isHandoffURL(_ url: URL) -> Bool {
        url.scheme?.lowercased() == "shiiru"
            && url.host?.lowercased() == "app-store"
            && url.path.isEmpty
            && url.query == nil
            && url.fragment == nil
    }

    static func makeAlert(onViewStore: @escaping () -> Void) -> UIAlertController {
        let alert = UIAlertController(
            title: String(localized: "Shiiru is now on the App Store"),
            message: String(localized: "This TestFlight build is temporary. Get the one-time purchase App Store version to keep using Shiiru and receive future updates."),
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: String(localized: "View on App Store"), style: .default) { _ in
            onViewStore()
        })
        alert.addAction(UIAlertAction(title: String(localized: "Continue Testing"), style: .cancel))
        return alert
    }

    static func present(
        from presenter: UIViewController,
        destinationURL: URL = productURL,
        openURL: @escaping OpenURL
    ) {
        guard isEnabled, presenter.presentedViewController == nil else { return }

        let alert = makeAlert { [weak presenter] in
            openURL(destinationURL) { success in
                guard !success else { return }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                    guard let presenter, presenter.presentedViewController == nil else { return }
                    presenter.present(makeOpenFailureAlert(), animated: true)
                }
            }
        }
        presenter.present(alert, animated: true)
    }

    private static func makeOpenFailureAlert() -> UIAlertController {
        let alert = UIAlertController(
            title: String(localized: "Unable to Open App Store"),
            message: String(localized: "Please open the App Store and search for “Shiiru” manually."),
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: String(localized: "OK"), style: .default))
        return alert
    }
}

struct MigrationPresentationGate {
    private var hasPresented = false

    mutating func claim(enabled: Bool) -> Bool {
        guard enabled, !hasPresented else { return false }
        hasPresented = true
        return true
    }

    mutating func reset() {
        hasPresented = false
    }
}

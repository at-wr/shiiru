import UIKit
import Messages

final class MessagesViewController: MSMessagesAppViewController {

    private let panel = StickerPanelViewController()
    private var migrationPromptGate = MigrationPresentationGate()

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .clear

        addChild(panel)
        panel.view.frame = view.bounds
        panel.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(panel.view)
        panel.didMove(toParent: self)

        panel.onOpenApp = { [weak self] in
            guard let url = URL(string: "shiiru://") else { return }
            self?.extensionContext?.open(url)
        }
    }

    override func willBecomeActive(with conversation: MSConversation) {
        super.willBecomeActive(with: conversation)
        panel.reload()
        panel.startWatchingManifest()

        guard migrationPromptGate.claim(enabled: AppStoreMigrationPrompt.isEnabled) else { return }
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            AppStoreMigrationPrompt.present(
                from: self,
                destinationURL: AppStoreMigrationPrompt.handoffURL
            ) { [weak self] url, completion in
                guard let context = self?.extensionContext else {
                    completion(false)
                    return
                }
                context.open(url, completionHandler: completion)
            }
        }
    }

    override func didBecomeActive(with conversation: MSConversation) {
        super.didBecomeActive(with: conversation)
        panel.reloadIfManifestChanged()
    }

    override func willResignActive(with conversation: MSConversation) {
        super.willResignActive(with: conversation)
        migrationPromptGate.reset()
    }
}

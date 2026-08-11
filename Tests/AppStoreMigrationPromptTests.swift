import XCTest
@testable import Shiiru

final class AppStoreMigrationPromptTests: XCTestCase {

    func testProductURLTargetsShiiruMessagesListing() {
        let components = URLComponents(
            url: AppStoreMigrationPrompt.productURL,
            resolvingAgainstBaseURL: false
        )

        XCTAssertEqual(components?.scheme, "https")
        XCTAssertEqual(components?.host, "apps.apple.com")
        XCTAssertEqual(components?.path, "/app/id6791303906")
        XCTAssertEqual(
            components?.queryItems,
            [URLQueryItem(name: "app", value: "messages")]
        )
    }

    func testPromptOffersStoreAndContinueActions() {
        let alert = AppStoreMigrationPrompt.makeAlert(onViewStore: {})

        XCTAssertEqual(alert.title, "Shiiru is now on the App Store")
        XCTAssertTrue(alert.message?.contains("one-time purchase") == true)
        XCTAssertEqual(
            alert.actions.compactMap(\.title),
            ["View on App Store", "Continue Testing"]
        )
        XCTAssertEqual(alert.actions.last?.style, .cancel)
    }

    func testNormalTestConfigurationDisablesCampaign() {
        XCTAssertFalse(AppStoreMigrationPrompt.isEnabled)
    }

    func testGateClaimsOnlyOnceUntilReset() {
        var gate = MigrationPresentationGate()

        XCTAssertTrue(gate.claim(enabled: true))
        XCTAssertFalse(gate.claim(enabled: true))

        gate.reset()

        XCTAssertTrue(gate.claim(enabled: true))
    }

    func testDisabledGateDoesNotConsumeFuturePresentation() {
        var gate = MigrationPresentationGate()

        XCTAssertFalse(gate.claim(enabled: false))
        XCTAssertTrue(gate.claim(enabled: true))
    }

    func testSceneDelegateOffersMigrationOnlyOncePerProcessLifetime() {
        let sceneDelegate = SceneDelegate()
        var presentationCount = 0

        sceneDelegate.presentMigrationPromptIfNeeded(enabled: true) {
            presentationCount += 1
        }
        sceneDelegate.presentMigrationPromptIfNeeded(enabled: true) {
            presentationCount += 1
        }

        XCTAssertEqual(presentationCount, 1)
    }
}

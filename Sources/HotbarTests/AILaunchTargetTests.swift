import XCTest
@testable import Hotbar

final class AILaunchTargetTests: XCTestCase {
    func testWebsiteTrimsWhitespaceAndOpensOnlyHTTPSDestination() throws {
        let target = try XCTUnwrap(AILaunchTarget.website("  https://example.com/chat \n"))
        XCTAssertEqual(target.displayName, "example.com")
        XCTAssertEqual(target.launchURL?.absoluteString, "https://example.com/chat")
        XCTAssertEqual(target.kind, .website)
    }

    func testRejectsNonWebSchemesCredentialsAndPromptLikeQueries() {
        for value in ["http://example.com", "file:///tmp/demo", "javascript:alert(1)", "claude://new",
                      "https://user:password@example.com", "https://example.com?q=clipboard",
                      "https://example.com/#prompt", "https://", "example.com"] {
            XCTAssertNil(AILaunchTarget.website(value), value)
            XCTAssertNil(AILaunchTarget(kind: .website, location: value).launchURL, value)
        }
    }

    func testRejectsMissingAppsAndNonApplications() throws {
        XCTAssertNil(AILaunchTarget.application(URL(fileURLWithPath: "/no-such-app.app")))
        XCTAssertNil(AILaunchTarget.application(URL(fileURLWithPath: "/bin/sh")))
        XCTAssertNil(AILaunchTarget(kind: .application, location: "/no-such-app.app").launchURL)
        XCTAssertNil(AILaunchTarget.application(try XCTUnwrap(URL(string: "https://example.com/Test.app"))))
    }

    func testTargetPersistenceAndClearPreserveExistingPreferences() throws {
        let suite = "Hotbar.AILaunchTargetTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        defaults.set("sentinel", forKey: "licenseKey")
        defaults.set(["1": ["title": "existing"]], forKey: "hotbarSlots")
        let settings = AppSettings(defaults: defaults)
        XCTAssertNil(settings.aiLaunchTarget)
        let target = try XCTUnwrap(AILaunchTarget.website("https://example.com"))
        settings.aiLaunchTarget = target
        XCTAssertEqual(AppSettings(defaults: defaults).aiLaunchTarget, target)
        settings.aiLaunchTarget = nil
        XCTAssertNil(AppSettings(defaults: defaults).aiLaunchTarget)
        XCTAssertEqual(defaults.string(forKey: "licenseKey"), "sentinel")
        XCTAssertEqual(defaults.dictionary(forKey: "hotbarSlots") as? [String: [String: String]],
                       ["1": ["title": "existing"]])
    }

    func testMalformedSavedDataDoesNotSelectADefaultService() throws {
        let suite = "Hotbar.AILaunchTargetTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        defaults.set(Data("invalid JSON".utf8), forKey: "aiLaunchTarget")
        XCTAssertNil(AppSettings(defaults: defaults).aiLaunchTarget)
    }
}

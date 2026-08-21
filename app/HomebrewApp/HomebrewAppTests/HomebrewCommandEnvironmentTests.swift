import Testing
@testable import HomebrewApp

struct HomebrewCommandEnvironmentTests {
    @Test func appliesAutoUpdateAndTapTrustPreferences() {
        let inherited = [
            "HOMEBREW_NO_AUTO_UPDATE": "1",
            "HOMEBREW_NO_REQUIRE_TAP_TRUST": "1",
            "PRESERVED_VALUE": "present"
        ]

        let enabled = HomebrewCommandEnvironment.make(
            inheriting: inherited,
            resolvedPATH: "/test/bin",
            allowsAutoUpdate: true,
            disablesTapTrustChecks: true,
            askpassPath: "/test/askpass"
        )
        let disabled = HomebrewCommandEnvironment.make(
            inheriting: inherited,
            resolvedPATH: "/test/bin",
            disablesTapTrustChecks: false,
            askpassPath: nil
        )

        #expect(enabled["HOMEBREW_NO_REQUIRE_TAP_TRUST"] == "1")
        #expect(enabled["HOMEBREW_NO_AUTO_UPDATE"] == nil)
        #expect(enabled["SUDO_ASKPASS"] == "/test/askpass")
        #expect(enabled["PRESERVED_VALUE"] == "present")
        #expect(disabled["HOMEBREW_NO_REQUIRE_TAP_TRUST"] == nil)
        #expect(disabled["HOMEBREW_NO_AUTO_UPDATE"] == "1")
    }
}

import Testing
@testable import HomebrewApp

struct TapTrustPanelModelTests {
    @Test @MainActor func summarizesAndSortsTapTrustStatus() {
        let model = TapTrustPanelModel()

        model.replaceTaps([
            HomebrewTap(name: "zeta/tools"),
            HomebrewTap(name: "homebrew/core", isOfficial: true, isTrusted: true),
            HomebrewTap(name: "alpha/apps", isTrusted: true)
        ])

        #expect(model.officialCount == 1)
        #expect(model.trustedCount == 1)
        #expect(model.untrustedCount == 1)
        #expect(model.totalCount == 3)
        #expect(model.visibleTaps.map(\.name) == ["alpha/apps", "homebrew/core", "zeta/tools"])
    }

    @Test @MainActor func filtersByTrustStatusAndLocalizedSearch() {
        let model = TapTrustPanelModel()
        model.replaceTaps([
            HomebrewTap(
                name: "alpha/apps",
                isTrusted: true,
                formulaNames: ["alpha/apps/package-finder"]
            ),
            HomebrewTap(name: "beta/tools"),
            HomebrewTap(name: "homebrew/core", isOfficial: true, isTrusted: true)
        ])

        model.filter = .official
        #expect(model.visibleTaps.map(\.name) == ["homebrew/core"])

        model.filter = .trusted
        #expect(model.visibleTaps.map(\.name) == ["alpha/apps"])

        model.filter = .untrusted
        #expect(model.visibleTaps.map(\.name) == ["beta/tools"])

        model.searchText = "ALPHA"
        #expect(model.visibleTaps.isEmpty)

        model.filter = .all
        #expect(model.visibleTaps.map(\.name) == ["alpha/apps"])

        model.searchText = "FINDER"
        #expect(model.visibleTaps.map(\.name) == ["alpha/apps"])
    }
}

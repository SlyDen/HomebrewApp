import Foundation
import Testing
@testable import HomebrewApp

struct PackageTapTrustFilterTests {
    @Test @MainActor func marksFormulaeAndCasksFromUntrustedTaps() async {
        let service = RecordingHomebrewService(
            installedTapsResult: [
                HomebrewTap(
                    name: "example/tools",
                    formulaNames: ["example/tools/widget-cli"],
                    caskTokens: ["example/tools/widget"]
                ),
                HomebrewTap(
                    name: "trusted/apps",
                    isTrusted: true,
                    caskTokens: ["trusted/apps/safe-app"]
                )
            ]
        )
        let library = PackageLibrary(service: service)
        let formula = makePackage(name: "widget-cli", kind: .formula)
        let cask = makePackage(name: "widget", kind: .cask)
        let trustedCask = makePackage(name: "safe-app", kind: .cask)
        library.packages = [formula, cask, trustedCask]

        await library.refreshTaps()

        #expect(library.untrustedTapNames(for: formula) == ["example/tools"])
        #expect(library.untrustedTapNames(for: cask) == ["example/tools"])
        #expect(library.untrustedTapNames(for: trustedCask).isEmpty)
        #expect(library.untrustedTaps(for: formula).map(\.name) == ["example/tools"])
    }

    @Test @MainActor func filtersInstalledPackagesToUntrustedTapsAndClearsFilter() async throws {
        let service = RecordingHomebrewService(
            installedTapsResult: [
                HomebrewTap(
                    name: "example/tools",
                    formulaNames: ["example/tools/widget-cli"]
                )
            ]
        )
        let library = PackageLibrary(service: service)
        let widget = makePackage(name: "widget-cli", kind: .formula)
        library.packages = [
            makePackage(name: "git", kind: .formula),
            widget
        ]
        await library.refreshTaps()

        library.showsOnlyPackagesFromUntrustedTaps = true

        #expect(library.filteredPackages.map(\.name) == ["widget-cli"])
        #expect(library.activeFilterCount == 1)

        let tap = try #require(library.taps.first)
        await library.setTapTrust(tap, shouldTrust: true)

        #expect(library.filteredPackages.isEmpty)
        #expect(library.untrustedTapNames(for: widget).isEmpty)
        #expect(library.untrustedTaps(for: widget).isEmpty)

        library.clearPackageFilters()

        #expect(library.filteredPackages.map(\.name) == ["git", "widget-cli"])
        #expect(library.showsOnlyPackagesFromUntrustedTaps == false)
    }

    @Test @MainActor func selectsInstalledTapPackageAndClearsFiltersThatHideIt() {
        let library = PackageLibrary(service: RecordingHomebrewService())
        let widget = makePackage(name: "widget-cli", kind: .formula)
        library.packages = [
            makePackage(name: "git", kind: .formula),
            widget
        ]
        library.searchText = "git"
        library.showsOnlyMultipleVersions = true

        let didSelect = library.selectInstalledPackage(named: "widget-cli", kind: .formula)

        #expect(didSelect)
        #expect(library.selectedPackageID == widget.id)
        #expect(library.searchText.isEmpty)
        #expect(library.activeFilterCount == 0)
        #expect(library.filteredPackages.map(\.name) == ["git", "widget-cli"])
    }

    @Test @MainActor func rejectsTapPackageThatIsNotInstalled() {
        let library = PackageLibrary(service: RecordingHomebrewService())

        let didSelect = library.selectInstalledPackage(named: "missing", kind: .formula)

        #expect(didSelect == false)
        #expect(library.selectedPackageID == nil)
    }

    private func makePackage(name: String, kind: ManagedPackageKind) -> InstalledPackageDTO {
        InstalledPackageDTO(
            name: name,
            kind: kind,
            summary: "Test package",
            homepage: nil,
            installedVersions: [
                InstalledVersionDTO(version: "1.0", isActive: true, installedOn: nil)
            ],
            installedOn: Date(timeIntervalSince1970: 0)
        )
    }
}

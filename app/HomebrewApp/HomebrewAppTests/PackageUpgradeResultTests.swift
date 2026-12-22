import Foundation
import SwiftData
import Testing
@testable import HomebrewApp

@MainActor
struct PackageUpgradeResultTests {
    @Test func recordsAndFiltersPerPackageBulkUpgradeResults() async throws {
        let library = PackageLibrary(service: PackageUpgradeTestService())
        let context = try makeModelContext()
        library.packages = [package(named: "alpha"), package(named: "beta"), package(named: "untouched")]
        library.searchText = "untouched"
        library.selectedPackageID = library.packages.last?.id
        library.showsOnlyOutdatedPackages = true

        await library.upgradeAll(cleanupAfterUpgrade: true, from: context)

        #expect(library.selectedUpgradeFilter == .allResults)
        #expect(library.activeFilterCount == 1)
        #expect(library.searchText.isEmpty)
        #expect(library.filteredPackages.map(\.name) == ["alpha", "beta"])
        #expect(library.selectedPackage?.name == "alpha")
        #expect(library.upgradeResults["homebrew:formula:alpha"]?.status == .succeeded)
        #expect(library.upgradeResults["homebrew:formula:beta"]?.status == .failed)
        #expect(
            library.upgradeResults["homebrew:formula:beta"]?.message
                == PackageUpgradeTestError.upgradeFailed.localizedDescription
        )

        library.selectedUpgradeFilter = .status(.succeeded)
        #expect(library.filteredPackages.map(\.name) == ["alpha"])

        library.selectedUpgradeFilter = .status(.failed)
        #expect(library.filteredPackages.map(\.name) == ["beta"])

        library.clearPackageFilters()
        #expect(library.filteredPackages.map(\.name) == ["alpha", "beta", "untouched"])
        #expect(library.activeFilterCount == 0)
    }

    @Test func assignsNamedErrorToItsPackageInsteadOfTheLatestActivePackage() async throws {
        let service = PackageUpgradeTestService(
            progressMessages: [
                "Upgrading alpha",
                "Upgrading beta",
                "Error: alpha: upgrade failed",
                "Warning: alpha: cleanup skipped"
            ]
        )
        let library = PackageLibrary(service: service)
        let context = try makeModelContext()
        library.packages = [package(named: "alpha"), package(named: "beta")]

        await library.upgradeAll(cleanupAfterUpgrade: false, from: context)

        #expect(library.upgradeResults["homebrew:formula:alpha"]?.status == .failed)
        #expect(
            library.upgradeResults["homebrew:formula:alpha"]?.message
                == "Error: alpha: upgrade failed"
        )
        #expect(library.upgradeResults["homebrew:formula:beta"]?.status == .succeeded)
    }

    @Test func showsSuccessAndNamedWarningAfterRefresh() async throws {
        let packages = [package(named: "alpha"), package(named: "beta"), package(named: "untouched")]
        let warning = "Warning: alpha: link skipped"
        let service = PackageUpgradeTestService(
            packages: packages,
            progressMessages: ["Upgrading alpha", "Upgrading user/tap/beta", warning],
            upgradeError: nil
        )
        let library = PackageLibrary(service: service)
        library.packages = packages
        library.selectedUpgradeFilter = .status(.failed)
        let context = try makeModelContext()

        await library.upgradeAll(cleanupAfterUpgrade: true, from: context)

        #expect(library.filteredPackages.map(\.name) == ["alpha", "beta"])
        #expect(library.upgradeResults[packages[0].id]?.message == warning)
        #expect(library.upgradeResults[packages[1].id]?.status == .succeeded)
        library.selectedUpgradeFilter = .status(.warning)
        #expect(library.filteredPackages.map(\.name) == ["alpha"])
    }

    @Test func noUpgradesRemovesPreviousResultFilterAndKeepsSearch() async throws {
        let packages = [package(named: "alpha"), package(named: "beta")]
        let service = PackageUpgradeTestService(packages: packages, progressMessages: [], upgradeError: nil)
        let library = PackageLibrary(service: service)
        library.packages = packages
        let context = try makeModelContext()
        await library.perform(.upgrade, package: packages[0], context: context)
        #expect(library.filteredPackages == [packages[0]])
        #expect(library.upgradeResults[packages[0].id]?.status == .succeeded)
        library.searchText = "beta"

        await library.upgradeAll(cleanupAfterUpgrade: false, from: context)

        #expect(library.upgradeResults.isEmpty)
        #expect(library.activeFilterCount == 0)
        #expect(library.filteredPackages == [packages[1]])
    }

    @Test func versionUpgradeShowsOnlyTargetWithWarning() async throws {
        let target = package(named: "alpha")
        let packages = [target, package(named: "beta")]
        let service = PackageUpgradeTestService(
            packages: packages,
            progressMessages: ["Warning: link skipped"],
            upgradeError: nil
        )
        let library = PackageLibrary(service: service)
        library.packages = packages
        let context = try makeModelContext()
        let version = try #require(target.installedVersions.first)

        await library.perform(.update, package: target, version: version, context: context)

        #expect(library.filteredPackages == [target])
        #expect(library.upgradeResults[target.id]?.status == .warning)
    }

    @Test func failedTargetedUpgradeOverridesWarning() async throws {
        let target = package(named: "alpha")
        let service = PackageUpgradeTestService(progressMessages: ["Warning: link skipped"])
        let library = PackageLibrary(service: service)
        library.packages = [target, package(named: "beta")]
        let context = try makeModelContext()

        await library.perform(.upgrade, package: target, context: context)

        #expect(library.filteredPackages == [target])
        #expect(library.upgradeResults[target.id]?.status == .failed)
    }

    @Test func commandRunnerFiltersOnlyRealUpgrades() async throws {
        let target = package(named: "alpha")
        let packages = [target, package(named: "beta")]
        let service = RecordingHomebrewService(
            installedPackagesResult: packages,
            installOutput: ["Warning: alpha: link skipped"]
        )
        let library = PackageLibrary(service: service)
        library.packages = packages
        let context = try makeModelContext()
        let preview = try HomebrewCommand(
            operation: .upgrade, packageName: target.name, packageKind: .formula, extraArguments: ["--dry-run"]
        )
        let upgrade = try HomebrewCommand(operation: .upgrade, packageName: target.name, packageKind: .formula)

        await library.runHomebrewCommand(preview, context: context)
        #expect(library.filteredPackages == packages)
        #expect(library.upgradeResults.isEmpty)
        await library.runHomebrewCommand(upgrade, context: context)
        #expect(library.filteredPackages == [target])
        #expect(library.upgradeResults[target.id]?.status == .warning)
    }

    /// Creates an isolated in-memory SwiftData context.
    private func makeModelContext() throws -> ModelContext {
        let configuration = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try ModelContainer(
            for: BrewPackage.self,
            BrewVersion.self,
            configurations: configuration
        )
        return ModelContext(container)
    }

    /// Creates a deterministic installed formula for result assertions.
    private func package(named name: String) -> InstalledPackageDTO {
        InstalledPackageDTO(
            name: name,
            kind: .formula,
            summary: "Test package",
            homepage: nil,
            installedVersions: [
                InstalledVersionDTO(version: "1.0", isActive: true, installedOn: .distantPast)
            ],
            installedOn: .distantPast
        )
    }
}

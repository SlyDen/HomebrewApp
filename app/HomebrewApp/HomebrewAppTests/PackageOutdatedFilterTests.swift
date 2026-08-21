import Foundation
import SwiftData
import Testing
@testable import HomebrewApp

struct PackageOutdatedFilterTests {
    @Test func decodesDedicatedHomebrewOutdatedResponse() throws {
        let data = Data(
            """
            {
              "formulae": [
                {
                  "name": "example/tap/custom-tool",
                  "installed_versions": ["1.0"],
                  "current_version": "1.1",
                  "pinned": false,
                  "pinned_version": null
                }
              ],
              "casks": [
                {
                  "name": "visual-studio-code",
                  "installed_versions": ["1.103.0"],
                  "current_version": "1.104.0",
                  "pinned": false,
                  "pinned_version": null
                }
              ]
            }
            """.utf8
        )

        let response = try JSONDecoder().decode(BrewOutdatedResponse.self, from: data)

        #expect(response.contains(name: "custom-tool", kind: .formula))
        #expect(response.contains(name: "visual-studio-code", kind: .cask))
        #expect(response.contains(name: "git", kind: .formula) == false)
    }

    @Test func dedicatedOutdatedResponseOverridesInstalledInfoState() throws {
        let data = Data(
            """
            {
              "name": "git",
              "installed": [],
              "outdated": false
            }
            """.utf8
        )

        let formula = try JSONDecoder().decode(BrewFormula.self, from: data)

        #expect(formula.package(kind: .formula, isOutdated: true).isOutdated)
    }

    @Test func decodesOutdatedFormulaFromHomebrewInfo() throws {
        let data = Data(
            """
            {
              "name": "git",
              "installed": [],
              "outdated": true
            }
            """.utf8
        )

        let formula = try JSONDecoder().decode(BrewFormula.self, from: data)

        #expect(formula.package(kind: .formula).isOutdated)
    }

    @Test func decodesOutdatedCaskFromHomebrewInfo() throws {
        let data = Data(
            """
            {
              "token": "visual-studio-code",
              "installed": "1.103.0",
              "outdated": true
            }
            """.utf8
        )

        let cask = try JSONDecoder().decode(BrewCask.self, from: data)

        #expect(cask.package(kind: .cask).isOutdated)
    }

    @Test @MainActor func filtersAndClearsOutdatedPackages() {
        let library = PackageLibrary(service: RecordingHomebrewService())
        library.packages = [
            makePackage(name: "git", kind: .formula, isOutdated: true),
            makePackage(name: "postgresql@17", kind: .formula),
            makePackage(name: "visual-studio-code", kind: .cask, isOutdated: true)
        ]

        library.showsOnlyOutdatedPackages = true

        #expect(library.filteredPackages.map(\.name) == ["git", "visual-studio-code"])
        #expect(library.activeFilterCount == 1)

        library.selectedKind = .cask

        #expect(library.filteredPackages.map(\.name) == ["visual-studio-code"])
        #expect(library.activeFilterCount == 2)

        library.clearPackageFilters()

        #expect(library.showsOnlyOutdatedPackages == false)
        #expect(library.activeFilterCount == 0)
        #expect(library.filteredPackages.map(\.name) == ["git", "postgresql@17", "visual-studio-code"])
    }

    @Test @MainActor func refreshesMetadataBeforeLoadingOutdatedPackages() async throws {
        let outdatedPackage = makePackage(name: "git", kind: .formula, isOutdated: true)
        let service = RecordingHomebrewService(installedPackagesResult: [outdatedPackage])
        let library = PackageLibrary(service: service)
        let context = try makeModelContext()
        library.showsOnlyOutdatedPackages = true

        await library.refresh(from: context, updatesHomebrewMetadata: true)

        #expect(service.recordedOperations == [.updateHomebrew, .installedPackages])
        #expect(library.filteredPackages.map(\.name) == ["git"])
        #expect(library.errorMessage == nil)
    }

    @Test func outdatedStateSurvivesCacheAndDiskUsageEnrichment() {
        let package = makePackage(name: "git", kind: .formula, isOutdated: true)
        let storedPackage = BrewPackage(
            id: package.id,
            name: package.name,
            kind: package.kind,
            packageSummary: package.summary,
            homepage: package.homepage,
            isOutdated: package.isOutdated,
            installedOn: package.installedOn
        )

        #expect(storedPackage.snapshot().isOutdated)
        #expect(package.withInstalledSize(1_024).isOutdated)
    }

    private func makePackage(
        name: String,
        kind: ManagedPackageKind,
        isOutdated: Bool = false
    ) -> InstalledPackageDTO {
        InstalledPackageDTO(
            name: name,
            kind: kind,
            summary: "Test package",
            homepage: nil,
            installedVersions: [
                InstalledVersionDTO(version: "1.0", isActive: true, installedOn: nil)
            ],
            isOutdated: isOutdated,
            installedOn: Date(timeIntervalSince1970: 0)
        )
    }

    @MainActor
    private func makeModelContext() throws -> ModelContext {
        let schema = Schema([BrewPackage.self, BrewVersion.self])
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: schema, configurations: [configuration])
        return ModelContext(container)
    }
}

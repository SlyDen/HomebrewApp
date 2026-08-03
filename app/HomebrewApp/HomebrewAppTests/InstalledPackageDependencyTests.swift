import Foundation
import Testing
@testable import HomebrewApp

struct InstalledPackageDependencyTests {
    @Test func decodesFormulaDependenciesFromHomebrewInfo() throws {
        let data = Data(
            """
            {
              "name": "git",
              "desc": "Distributed revision control system",
              "homepage": "https://git-scm.com",
              "dependencies": ["gettext", "pcre2"],
              "build_dependencies": ["pkgconf"],
              "installed": [
                {
                  "version": "2.50.1",
                  "installed_on_request": true,
                  "installed_as_dependency": false,
                  "time": 1750000000
                }
              ]
            }
            """.utf8
        )

        let formula = try JSONDecoder().decode(BrewFormula.self, from: data)
        let package = formula.package(kind: .formula)

        #expect(package.dependencies == ["gettext", "pcre2"])
        #expect(package.buildDependencies == ["pkgconf"])
    }

    @Test func dependencyMetadataSurvivesCacheRoundTrip() {
        let package = InstalledPackageDTO(
            name: "git",
            kind: .formula,
            summary: "Distributed revision control system",
            homepage: URL(string: "https://git-scm.com"),
            dependencies: ["gettext", "pcre2"],
            buildDependencies: ["pkgconf"],
            installedVersions: [
                InstalledVersionDTO(version: "2.50.1", isActive: true, installedOn: nil)
            ],
            installedOn: Date(timeIntervalSince1970: 1_750_000_000)
        )
        let storedPackage = BrewPackage(
            id: package.id,
            name: package.name,
            kind: package.kind,
            packageSummary: package.summary,
            homepage: package.homepage,
            dependencies: package.dependencies,
            buildDependencies: package.buildDependencies,
            installedOn: package.installedOn,
            versions: package.installedVersions.map {
                BrewVersion(version: $0.version, isActive: $0.isActive, installedOn: $0.installedOn)
            }
        )

        let cachedPackage = storedPackage.snapshot()

        #expect(cachedPackage.dependencies == package.dependencies)
        #expect(cachedPackage.buildDependencies == package.buildDependencies)
    }

    @Test func diskUsageEnrichmentPreservesDependencyMetadata() {
        let package = InstalledPackageDTO(
            name: "git",
            kind: .formula,
            summary: "Distributed revision control system",
            homepage: nil,
            dependencies: ["gettext"],
            buildDependencies: ["pkgconf"],
            installedVersions: [],
            installedOn: Date(timeIntervalSince1970: 1_750_000_000)
        )

        let enrichedPackage = package.withInstalledSize(1_024)

        #expect(enrichedPackage.dependencies == package.dependencies)
        #expect(enrichedPackage.buildDependencies == package.buildDependencies)
    }

    @Test @MainActor func selectingInstalledDependencyRevealsItsPackage() {
        let library = PackageLibrary(service: RecordingHomebrewService())
        let sourcePackage = makePackage(name: "git", dependencies: ["gettext"])
        let dependencyPackage = makePackage(name: "gettext")
        library.packages = [sourcePackage, dependencyPackage]
        library.selectedPackageID = sourcePackage.id

        let didSelect = library.selectInstalledPackage(named: "gettext", kind: .formula)

        #expect(didSelect)
        #expect(library.selectedPackageID == dependencyPackage.id)
        #expect(library.selectedPackage == dependencyPackage)
    }

    @Test @MainActor func indexesInstalledRuntimeAndBuildDependents() {
        let library = PackageLibrary(service: RecordingHomebrewService())
        library.packages = [
            makePackage(name: "gettext"),
            makePackage(name: "zlib", dependencies: ["gettext"]),
            makePackage(name: "autoconf", buildDependencies: ["gettext"]),
            makePackage(
                name: "git",
                dependencies: ["gettext"],
                buildDependencies: ["gettext"]
            ),
            makePackage(name: "unrelated")
        ]

        let dependents = library.installedFormulaDependents(of: "gettext")

        #expect(
            dependents == [
                InstalledFormulaDependent(name: "autoconf", isBuildOnly: true),
                InstalledFormulaDependent(name: "git", isBuildOnly: false),
                InstalledFormulaDependent(name: "zlib", isBuildOnly: false)
            ]
        )
        #expect(library.installedFormulaDependents(of: "unrelated").isEmpty)
    }

    private func makePackage(
        name: String,
        dependencies: [String] = [],
        buildDependencies: [String] = []
    ) -> InstalledPackageDTO {
        InstalledPackageDTO(
            name: name,
            kind: .formula,
            summary: "Test formula",
            homepage: nil,
            dependencies: dependencies,
            buildDependencies: buildDependencies,
            installedVersions: [
                InstalledVersionDTO(version: "1.0", isActive: true, installedOn: nil)
            ],
            installedOn: Date(timeIntervalSince1970: 0)
        )
    }
}

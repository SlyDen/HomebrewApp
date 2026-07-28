import Foundation
import Testing
@testable import HomebrewApp

@MainActor
struct FormulaRegistryStoreTests {
    @Test func decodesOfficialFormulaMetadataShape() throws {
        let data = Data(
            """
            {
              "name": "wget",
              "full_name": "wget",
              "tap": "homebrew/core",
              "aliases": ["wget2"],
              "desc": "Internet file retriever",
              "homepage": "https://www.gnu.org/software/wget/",
              "license": "GPL-3.0-or-later",
              "versions": { "stable": "1.25.0", "head": "HEAD", "bottle": true },
              "dependencies": ["gettext", "libidn2"],
              "build_dependencies": ["pkgconf"],
              "keg_only": false,
              "deprecated": false,
              "disabled": false
            }
            """.utf8
        )

        let formula = try JSONDecoder().decode(FormulaRegistryFormula.self, from: data)

        #expect(formula.name == "wget")
        #expect(formula.summary == "Internet file retriever")
        #expect(formula.versions.stable == "1.25.0")
        #expect(formula.versions.hasBottle)
        #expect(formula.dependencies == ["gettext", "libidn2"])
        #expect(formula.buildDependencies == ["pkgconf"])
        #expect(formula.registryPage?.absoluteString == "https://formulae.brew.sh/formula/wget")
    }

    @Test func decodesOfficialCaskMetadataShape() throws {
        let data = Data(
            """
            {
              "token": "material-maker",
              "full_token": "material-maker",
              "old_tokens": ["materialmaker"],
              "tap": "homebrew/cask",
              "name": ["Material Maker"],
              "desc": "Procedural material authoring and 3D painting tool",
              "homepage": "https://rodzilla.itch.io/material-maker",
              "version": "1.7",
              "deprecated": false,
              "disabled": false
            }
            """.utf8
        )

        let cask = try JSONDecoder().decode(FormulaRegistryCask.self, from: data)
        let package = cask.catalogItem

        #expect(package.name == "material-maker")
        #expect(package.kind == .cask)
        #expect(package.tap == "homebrew/cask")
        #expect(package.aliases == ["materialmaker"])
        #expect(package.versions.stable == "1.7")
        #expect(package.registryPage?.absoluteString == "https://formulae.brew.sh/cask/material-maker")
    }

    @Test func combinesOfficialFormulaAndCaskCatalogs() throws {
        let formulaData = Data(
            """
            [{
              "name": "wget",
              "full_name": "wget",
              "tap": "homebrew/core",
              "desc": "Internet file retriever",
              "versions": { "stable": "1.25.0", "head": null, "bottle": true }
            }]
            """.utf8
        )
        let caskData = Data(
            """
            [{
              "token": "material-maker",
              "full_token": "material-maker",
              "tap": "homebrew/cask",
              "desc": "Procedural material authoring and 3D painting tool",
              "version": "1.7"
            }]
            """.utf8
        )

        let catalog = try FormulaRegistryService.decodeCatalog(
            formulaData: formulaData,
            caskData: caskData
        )

        #expect(catalog.map(\.id) == ["formula:wget", "cask:material-maker"])
    }

    @Test func searchesNamesAliasesAndDescriptions() async {
        let store = FormulaRegistryStore(
            service: StubFormulaRegistryService(formulae: FormulaRegistryFixtures.formulae)
        )
        await store.load()

        store.searchText = "rg"
        #expect(store.searchResults.map(\.name) == ["ripgrep"])

        store.searchText = "revision control"
        #expect(store.searchResults.map(\.name) == ["git"])

        store.searchText = "postgres"
        #expect(store.searchResults.map(\.name) == ["libpq"])
    }

    @Test func repairsSelectionWhenSearchChanges() async {
        let store = FormulaRegistryStore(
            service: StubFormulaRegistryService(formulae: FormulaRegistryFixtures.formulae)
        )
        await store.load()
        store.selectedFormulaID = "formula:ripgrep"

        store.searchText = "Postgres"

        #expect(store.selectedFormulaID == "formula:libpq")
        #expect(store.selectedFormula?.name == "libpq")
    }

    @Test func whitespaceQueryShowsFullSortedCatalog() async {
        let store = FormulaRegistryStore(
            service: StubFormulaRegistryService(formulae: FormulaRegistryFixtures.formulae.reversed())
        )
        await store.load()

        store.searchText = "   \n"

        #expect(store.searchResults.map(\.name) == ["git", "libpq", "ripgrep"])
    }

    @Test func includesFormulaeAndCasksFromInstalledTapsInSearch() async {
        let store = FormulaRegistryStore(
            service: StubFormulaRegistryService(formulae: FormulaRegistryFixtures.formulae)
        )
        store.setTappedCatalogItems(
            HomebrewTap(
                name: "darrylmorley/whatcable",
                formulaNames: ["darrylmorley/whatcable/whatcable-cli"],
                caskTokens: ["darrylmorley/whatcable/whatcable"]
            ).catalogItems
        )
        await store.load()

        store.searchText = "whatcable"

        #expect(
            store.searchResults.map(\.fullName) == [
                "darrylmorley/whatcable/whatcable",
                "darrylmorley/whatcable/whatcable-cli"
            ]
        )
        #expect(store.searchResults.map(\.kind) == [.cask, .formula])
        #expect(store.selectedFormula?.tap == "darrylmorley/whatcable")
    }
}

private nonisolated struct StubFormulaRegistryService: FormulaRegistryServicing {
    let formulae: [FormulaRegistryFormula]

    @concurrent func fetchCatalog(forceRefresh: Bool) async throws -> [FormulaRegistryFormula] {
        formulae
    }
}

private nonisolated enum FormulaRegistryFixtures {
    static let formulae = [
        FormulaRegistryFormula(
            name: "git",
            summary: "Distributed revision control system",
            versions: FormulaRegistryVersions(stable: "2.50.1", head: "HEAD", hasBottle: true)
        ),
        FormulaRegistryFormula(
            name: "libpq",
            aliases: ["postgresql-client"],
            summary: "Postgres C API library",
            versions: FormulaRegistryVersions(stable: "17.5", head: nil, hasBottle: true)
        ),
        FormulaRegistryFormula(
            name: "ripgrep",
            aliases: ["rg"],
            summary: "Search tool like grep",
            versions: FormulaRegistryVersions(stable: "14.1.1", head: "HEAD", hasBottle: true)
        )
    ]
}

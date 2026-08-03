import Foundation
import SwiftData
import Testing
@testable import HomebrewApp

struct HomebrewCustomInstallTests {
    @Test @MainActor func passesOptionsAndPublishesOutput() async throws {
        let installedFormula = InstalledPackageDTO(
            name: "wget",
            kind: .formula,
            summary: "Internet file retriever",
            homepage: nil,
            installedVersions: [
                InstalledVersionDTO(version: "1.25.0", isActive: true, installedOn: nil)
            ],
            installedOn: Date(timeIntervalSince1970: 0)
        )
        let service = RecordingHomebrewService(
            installedPackagesResult: [installedFormula],
            installOutput: ["==> Fetching wget", "==> Installing wget"]
        )
        let library = PackageLibrary(service: service)
        let context = try makeModelContext()
        library.disablesTapTrustChecks = true
        let command = try HomebrewInstallCommand(
            packageName: "wget",
            kind: .formula,
            extraParameters: "--HEAD --build-from-source"
        )

        let didInstall = await library.installPackage(using: command, context: context)
        let expectedCommand = try command.homebrewCommand

        #expect(didInstall)
        #expect(
            service.recordedOperations == [
                .runCommand(expectedCommand),
                .installedPackages
            ]
        )
        #expect(service.recordedTrustCheckSettings == [true, true])
        #expect(library.homebrewCommand == expectedCommand)
        #expect(library.homebrewCommandOutput == ["==> Fetching wget", "==> Installing wget"])
        #expect(library.homebrewCommandStatus == .succeeded)
    }

    @Test(
        "Runs read-only targetless commands without refreshing packages",
        arguments: [
            HomebrewCommandOperation.missing,
            .doctor,
            .vulns,
            .update
        ]
    )
    @MainActor
    func runsReadOnlyTargetlessCommandWithoutRefreshingPackages(
        _ operation: HomebrewCommandOperation
    ) async throws {
        let service = RecordingHomebrewService(
            installOutput: ["Command output"]
        )
        let library = PackageLibrary(service: service)
        let context = try makeModelContext()
        library.disablesTapTrustChecks = true
        let command = try HomebrewCommand(operation: operation)

        let didRun = await library.runHomebrewCommand(command, context: context)

        #expect(didRun)
        #expect(service.recordedOperations == [.runCommand(command)])
        #expect(service.recordedTrustCheckSettings == [true])
        #expect(library.homebrewCommandOutput == ["Command output"])
        #expect(library.homebrewCommandStatus == .succeeded)
    }

    @Test @MainActor func uninstallsTypedPackageAndRefreshesInstalledState() async throws {
        let service = RecordingHomebrewService(installedPackagesResult: [])
        let library = PackageLibrary(service: service)
        let context = try makeModelContext()
        library.packages = [
            InstalledPackageDTO(
                name: "whatcable",
                kind: .cask,
                summary: "USB-C cable information",
                homepage: nil,
                installedVersions: [
                    InstalledVersionDTO(version: "1.0.0", isActive: true, installedOn: nil)
                ],
                installedOn: Date(timeIntervalSince1970: 0)
            )
        ]
        let command = try HomebrewCommand(
            operation: .uninstall,
            packageName: "darrylmorley/whatcable/whatcable",
            packageKind: .cask,
            extraParameters: "--force"
        )

        let didRun = await library.runHomebrewCommand(command, context: context)

        #expect(didRun)
        #expect(service.recordedOperations == [.runCommand(command), .installedPackages])
        #expect(command.arguments == [
            "uninstall",
            "--cask",
            "--force",
            "darrylmorley/whatcable/whatcable"
        ])
        #expect(library.packages.isEmpty)
        #expect(library.homebrewCommandStatus == .succeeded)
    }

    @MainActor
    private func makeModelContext() throws -> ModelContext {
        let configuration = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try ModelContainer(
            for: BrewPackage.self,
            BrewVersion.self,
            configurations: configuration
        )
        return ModelContext(container)
    }
}

import Foundation
import SwiftData
import Testing
@testable import HomebrewApp

struct PackageLibraryCancellationTests {
    @Test @MainActor func refreshIgnoresBridgedCancellationError() async throws {
        let service = BridgedCancellationHomebrewService()
        let library = PackageLibrary(service: service)
        let context = try makeModelContext()

        await library.refresh(from: context)

        #expect(library.errorMessage == nil)
        #expect(library.isLoading == false)
        #expect(library.logs.contains { $0.title == "Package refresh cancelled" })
        #expect(library.logs.contains { $0.title == "Refresh failed" } == false)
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

private struct BridgedCancellationHomebrewService: HomebrewServicing {
    func installedPackages(disablesTapTrustChecks: Bool) async throws -> [InstalledPackageDTO] {
        let nativeCancellation = CancellationError() as NSError
        throw NSError(
            domain: nativeCancellation.domain,
            code: nativeCancellation.code
        )
    }

    func installedTaps(disablesTapTrustChecks: Bool) async throws -> [HomebrewTap] {
        []
    }

    func addTap(name: String, disablesTapTrustChecks: Bool) async throws {}

    func removeTap(name: String, disablesTapTrustChecks: Bool) async throws {}

    func trustTap(name: String, disablesTapTrustChecks: Bool) async throws {}

    func untrustTap(name: String, disablesTapTrustChecks: Bool) async throws {}

    func runCommand(
        _ command: HomebrewCommand,
        disablesTapTrustChecks: Bool,
        output: HomebrewProgressHandler?
    ) async throws {}

    func updateHomebrew(disablesTapTrustChecks: Bool) async throws {}

    func upgradeAll(
        disablesTapTrustChecks: Bool,
        progress: HomebrewProgressHandler?
    ) async throws {}

    func cleanup(disablesTapTrustChecks: Bool) async throws {}

    func deleteVersion(
        packageName: String,
        version: String,
        disablesTapTrustChecks: Bool
    ) async throws {}

    func makeVersionActive(
        packageName: String,
        version: String,
        disablesTapTrustChecks: Bool
    ) async throws {}

    func update(
        packageName: String,
        version: String?,
        disablesTapTrustChecks: Bool,
        progress: HomebrewProgressHandler?
    ) async throws {}

    func reinstall(
        packageName: String,
        force: Bool,
        disablesTapTrustChecks: Bool
    ) async throws {}

    func delete(packageName: String, disablesTapTrustChecks: Bool) async throws {}
}

import Foundation
import Observation
import SwiftData

// Observable state, package operations, persistence, and tap workflows share actor-isolated state.
// swiftlint:disable file_length

/// Main observable state container for the package browser.
///
/// `PackageLibrary` coordinates three responsibilities:
///
/// - Loading cached package snapshots from SwiftData for quick startup.
/// - Refreshing live package data through `HomebrewServicing`.
/// - Preparing UI state such as filtering, selection, errors, logs, and JSON export data.
///
/// The type is main-actor isolated because SwiftUI observes it directly and
/// because it reads and writes `ModelContext` values supplied by the view layer.
@MainActor
@Observable
final class PackageLibrary {
    private let service: any HomebrewServicing
    private let maximumLogCount = 500
    private let maximumCommandOutputLineCount = 500

    /// Current in-memory package snapshots rendered by the UI.
    var packages: [InstalledPackageDTO] = [] {
        didSet {
            recomputeFilteredPackages()
            recomputeInstalledFormulaDependents()
        }
    }

    /// Navigation identity for the selected package detail screen.
    var selectedPackageID: InstalledPackageDTO.ID?

    /// User-entered search text applied to package names and summaries.
    var searchText = "" {
        didSet { recomputeFilteredPackages() }
    }

    /// Optional package-kind filter selected from the toolbar menu.
    var selectedKind: ManagedPackageKind? {
        didSet { recomputeFilteredPackages() }
    }

    /// Ordering applied to the installed package sidebar.
    var sortOption: PackageSortOption = .name {
        didSet { recomputeFilteredPackages() }
    }

    /// Whether the list should only show packages with more than one installed version.
    var showsOnlyMultipleVersions = false {
        didSet { recomputeFilteredPackages() }
    }

    /// Whether the list should only show packages Homebrew reports as outdated.
    var showsOnlyOutdatedPackages = false {
        didSet { recomputeFilteredPackages() }
    }

    /// Whether the list should only show packages contributed by untrusted taps.
    var showsOnlyPackagesFromUntrustedTaps = false {
        didSet { recomputeFilteredPackages() }
    }

    /// Optional result filter for the latest package upgrade operation.
    var selectedUpgradeStatus: PackageUpgradeStatus? {
        didSet { recomputeFilteredPackages() }
    }

    /// Per-package results from the latest upgrade operation in this app session.
    private(set) var upgradeResults: [InstalledPackageDTO.ID: PackageUpgradeResult] = [:] {
        didSet { recomputeFilteredPackages() }
    }

    /// Packages prepared for display after applying every active filter and sort.
    private(set) var filteredPackages: [InstalledPackageDTO] = []

    /// Whether a refresh or package action is currently in progress.
    var isLoading = false

    /// Whether child Homebrew commands bypass non-official tap trust checks.
    var disablesTapTrustChecks = false

    /// Concise live status parsed from the currently running Homebrew command.
    var currentCommandProgress: String?

    /// Whether the bottom execution log panel is visible.
    var isLogPanelPresented = false

    /// Color-coded operation log entries shown in the bottom panel.
    var logs: [PackageLogEntry] = []

    /// User-facing error message shown by the status bar.
    var errorMessage: String?

    /// Validated command used by the latest command-form operation.
    private(set) var homebrewCommand: HomebrewCommand?

    /// Complete line-oriented output from the latest command-form operation.
    private(set) var homebrewCommandOutput: [String] = []

    /// Result state for the latest command-form operation.
    private(set) var homebrewCommandStatus: HomebrewCommandStatus = .idle

    /// Pre-encoded JSON data used by `PackageExportDocument`.
    var exportData: Data?

    /// Installed Homebrew taps available to the package catalog.
    private(set) var taps: [HomebrewTap] = [] {
        didSet { rebuildUntrustedPackageIndex() }
    }

    /// Tap names for installed-package identities contributed by untrusted taps.
    private(set) var untrustedTapNamesByPackageID: [InstalledPackageDTO.ID: [String]] = [:]

    /// Installed formulae indexed by each dependency name they declare.
    private(set) var installedFormulaDependentsByName: [String: [InstalledFormulaDependent]] = [:]

    /// Searchable formulae and casks contributed by installed taps.
    private(set) var tappedCatalogItems: [FormulaRegistryFormula] = []

    /// Whether a tap list or mutation command is currently running.
    private(set) var isLoadingTaps = false

    /// User-facing status for the active tap operation.
    private(set) var tapOperationMessage: String?

    /// User-facing failure from the most recent tap operation.
    var tapErrorMessage: String?

    /// Identifies the command whose streamed callbacks may update live progress.
    @ObservationIgnored private var activeProgressSessionID: UUID?

    /// Package currently being handled by the active bulk upgrade command.
    @ObservationIgnored private var activeBulkUpgradePackageID: InstalledPackageDTO.ID?

    /// Packages mentioned in the active bulk-upgrade output.
    @ObservationIgnored private var bulkUpgradePackageIDs: Set<InstalledPackageDTO.ID> = []

    /// Package-specific errors detected while the bulk command continues running.
    @ObservationIgnored private var bulkUpgradeFailureMessages: [InstalledPackageDTO.ID: String] = [:]

    /// Creates a package library backed by the supplied service.
    ///
    /// - Parameter service: Optional service override for previews and tests. When
    ///   omitted, `HomebrewServiceFactory` selects the platform service.
    init(service: (any HomebrewServicing)? = nil) {
        self.service = service ?? HomebrewServiceFactory.make()
        appendLog(.info, "Package library ready", detail: "Waiting for cache load or refresh.")
    }

    /// The currently selected package, if it is still present in the latest data.
    var selectedPackage: InstalledPackageDTO? {
        guard let selectedPackageID else { return filteredPackages.first }
        return packages.first { $0.id == selectedPackageID }
    }

    /// Number of package-list filters currently narrowing the visible rows.
    var activeFilterCount: Int {
        (selectedKind == nil ? 0 : 1)
            + (showsOnlyMultipleVersions ? 1 : 0)
            + (showsOnlyOutdatedPackages ? 1 : 0)
            + (showsOnlyPackagesFromUntrustedTaps ? 1 : 0)
            + (selectedUpgradeStatus == nil ? 0 : 1)
    }

    /// Clears every package-list filter.
    func clearPackageFilters() {
        selectedKind = nil
        showsOnlyMultipleVersions = false
        showsOnlyOutdatedPackages = false
        showsOnlyPackagesFromUntrustedTaps = false
        selectedUpgradeStatus = nil
        repairSelection()
    }

    /// Returns untrusted taps that contribute the installed package.
    func untrustedTapNames(for package: InstalledPackageDTO) -> [String] {
        untrustedTapNamesByPackageID[package.id] ?? []
    }

    /// Returns untrusted installed taps that contribute the package.
    func untrustedTaps(for package: InstalledPackageDTO) -> [HomebrewTap] {
        let tapNames = Set(untrustedTapNames(for: package))
        return taps.filter { tapNames.contains($0.name) }
    }

    /// Returns whether Homebrew currently reports the named package as installed.
    ///
    /// - Parameters:
    ///   - name: Exact package name or cask token published by Homebrew.
    ///   - kind: Package category that must match the installed snapshot.
    func isPackageInstalled(named name: String, kind: ManagedPackageKind) -> Bool {
        packages.contains { package in
            package.kind == kind && package.name == name
        }
    }

    /// Returns installed formulae that declare the named formula as a dependency.
    func installedFormulaDependents(of name: String) -> [InstalledFormulaDependent] {
        installedFormulaDependentsByName[name] ?? []
    }

    /// Selects an installed package, removing active filters only when they hide it.
    ///
    /// - Parameters:
    ///   - name: Exact installed formula name or cask token.
    ///   - kind: Package kind that disambiguates formulae and casks with the same name.
    /// - Returns: Whether an installed package matched and is ready to reveal.
    @discardableResult
    func selectInstalledPackage(named name: String, kind: ManagedPackageKind) -> Bool {
        guard let package = packages.first(where: { candidate in
            candidate.kind == kind && candidate.name == name
        }) else { return false }

        if filteredPackages.contains(where: { $0.id == package.id }) == false {
            searchText = ""
            clearPackageFilters()
        }

        selectedPackageID = package.id
        return true
    }

    /// Installs a package selected from the Homebrew catalog and refreshes the
    /// installed package snapshot afterward.
    ///
    /// - Parameters:
    ///   - packageName: Short or tap-qualified package name published by Homebrew.
    ///   - kind: Whether the package is a formula or cask.
    ///   - context: SwiftData model context used by the follow-up refresh.
    func installPackage(
        named packageName: String,
        kind: ManagedPackageKind,
        context: ModelContext
    ) async {
        do {
            let command = try HomebrewInstallCommand(packageName: packageName, kind: kind)
            await installPackage(using: command, context: context)
        } catch {
            errorMessage = error.localizedDescription
            homebrewCommandStatus = .failed(error.localizedDescription)
            appendLog(.error, "\(kind.title) installation failed", detail: error.localizedDescription)
        }
    }

    /// Runs one validated install command and refreshes installed package state.
    ///
    /// All install entry points call this method so catalog installs, custom
    /// installs, and the command runner share authentication, trust settings,
    /// output delivery, logging, and persistence refresh behavior.
    ///
    /// - Parameters:
    ///   - command: Validated, type-qualified Homebrew command.
    ///   - context: SwiftData model context used by the follow-up refresh.
    /// - Returns: Whether Homebrew completed the install command successfully.
    @discardableResult
    func installPackage(
        using command: HomebrewInstallCommand,
        context: ModelContext
    ) async -> Bool {
        do {
            return await runHomebrewCommand(
                try command.homebrewCommand,
                context: context
            )
        } catch {
            errorMessage = error.localizedDescription
            homebrewCommandStatus = .failed(error.localizedDescription)
            appendLog(.error, "\(command.kind.title) installation failed", detail: error.localizedDescription)
            return false
        }
    }

    /// Runs one command from the native allow-list and refreshes package state where needed.
    ///
    /// - Parameters:
    ///   - command: Validated operation and direct Homebrew argument vector.
    ///   - context: SwiftData model context used by an applicable follow-up refresh.
    /// - Returns: Whether Homebrew completed the selected command successfully.
    @discardableResult
    func runHomebrewCommand(
        _ command: HomebrewCommand,
        context: ModelContext
    ) async -> Bool {
        guard canRun(command) else { return false }

        let progressSessionID = prepareCommand(command)

        do {
            try await service.runCommand(
                command,
                disablesTapTrustChecks: disablesTapTrustChecks
            ) { [weak self] line in
                guard let self, activeProgressSessionID == progressSessionID else { return }
                currentCommandProgress = line
                appendCommandOutput(line)
            }
            activeProgressSessionID = nil
            homebrewCommandStatus = .succeeded
            appendLog(
                .success,
                String(localized: command.operation.completionTitle),
                detail: command.displayString
            )

            if command.operation.refreshesInstalledPackages {
                currentCommandProgress = "Refreshing installed packages"
                await refresh(from: context)
                currentCommandProgress = nil
                isLoading = false
            } else {
                finishCommand()
            }
            return true
        } catch is CancellationError {
            recordCancelledCommand(command)
        } catch {
            recordFailedCommand(command, error: error)
        }

        finishCommand()
        return false
    }

    /// Loads package snapshots from SwiftData into memory.
    ///
    /// Call this before a live refresh so the app can render the last known package
    /// list immediately.
    ///
    /// - Parameter context: SwiftData model context provided by the view hierarchy.
    func loadCachedPackages(from context: ModelContext) throws {
        appendLog(.state, "Loading cached packages", detail: "Reading SwiftData package cache.")
        let descriptor = FetchDescriptor<BrewPackage>(sortBy: [SortDescriptor(\BrewPackage.name)])
        packages = try context.fetch(descriptor).map { $0.snapshot() }
        repairSelection()
        appendLog(.success, "Loaded cache", detail: "\(packages.count) packages available from local cache.")
    }

    /// Refreshes packages from the service and persists the resulting snapshot.
    ///
    /// Errors are captured in `errorMessage` so the view can display them without
    /// needing its own command or persistence error handling.
    ///
    /// - Parameters:
    ///   - context: SwiftData model context used to upsert cached records.
    ///   - updatesHomebrewMetadata: Whether to run `brew update` before querying
    ///     installed and outdated package state.
    func refresh(from context: ModelContext, updatesHomebrewMetadata: Bool = false) async {
        isLoading = true
        errorMessage = nil
        appendLog(.state, "Refreshing package list", detail: "Fetching current Homebrew package state.")

        do {
            if updatesHomebrewMetadata {
                currentCommandProgress = "Updating Homebrew metadata"
                appendLog(.command, "Executing command", detail: "brew update")
                try await service.updateHomebrew(disablesTapTrustChecks: disablesTapTrustChecks)
                appendLog(.success, "Homebrew update completed", detail: "Package metadata is current.")
            }

            currentCommandProgress = "Refreshing installed packages"
            appendLog(.command, "Executing command", detail: "brew outdated --json=v2")
            appendLog(.command, "Executing command", detail: "brew info --json=v2 --installed")
            let livePackages = try await service.installedPackages(
                disablesTapTrustChecks: disablesTapTrustChecks
            )
            appendLog(
                .success,
                "Fetched package list",
                detail: "Homebrew returned \(livePackages.count) installed packages."
            )
            try upsert(livePackages, in: context)
            packages = livePackages.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
            repairSelection()
            appendLog(.success, "Package list refreshed", detail: "Cache and visible package list are up to date.")
        } catch {
            if Self.isCancellation(error) {
                appendLog(.info, "Package refresh cancelled")
            } else {
                errorMessage = error.localizedDescription
                appendLog(.error, "Refresh failed", detail: error.localizedDescription)
            }
        }

        currentCommandProgress = nil
        isLoading = false
        appendLog(.state, "Idle", detail: "No package operation is currently running.")
    }

    /// Recognizes native and Foundation-bridged cancellation errors.
    ///
    /// Errors crossing a continuation or Foundation boundary can arrive as an
    /// `NSError` with the same domain and code as `CancellationError`, which no
    /// longer succeeds in an `is CancellationError` check.
    private static func isCancellation(_ error: any Error) -> Bool {
        if error is CancellationError || Task.isCancelled {
            return true
        }

        let cocoaError = error as NSError
        let swiftCancellation = CancellationError() as NSError
        let isSwiftCancellation = cocoaError.domain == swiftCancellation.domain
            && cocoaError.code == swiftCancellation.code
        let isURLCancellation = cocoaError.domain == NSURLErrorDomain
            && cocoaError.code == NSURLErrorCancelled
        return isSwiftCancellation || isURLCancellation
    }
}

extension PackageLibrary {
    // The method deliberately reads as the ordered update, upgrade, cleanup, and refresh workflow.
    // swiftlint:disable function_body_length
    /// Upgrades every outdated Homebrew package, optionally performs a full
    /// cleanup, and refreshes the package cache afterward.
    ///
    /// Cleanup runs only after a successful upgrade. A cleanup failure is surfaced
    /// to the user but does not prevent the package list from reflecting upgrades
    /// that already completed.
    ///
    /// - Parameters:
    ///   - cleanupAfterUpgrade: Whether to run `brew cleanup` after upgrading.
    ///   - context: SwiftData model context used by the follow-up refresh.
    func upgradeAll(cleanupAfterUpgrade: Bool, from context: ModelContext) async {
        upgradeResults = [:]
        repairSelectionIfUpgradeFilterIsActive()
        activeBulkUpgradePackageID = nil
        bulkUpgradePackageIDs = []
        bulkUpgradeFailureMessages = [:]
        isLoading = true
        errorMessage = nil
        currentCommandProgress = "Updating Homebrew metadata"
        appendLog(
            .state,
            "Updating Homebrew",
            detail: "Fetching the latest Homebrew and formula metadata before upgrading."
        )
        appendLog(.command, "Executing command", detail: "brew update")

        do {
            try await service.updateHomebrew(disablesTapTrustChecks: disablesTapTrustChecks)
            appendLog(.success, "Homebrew update completed", detail: "Homebrew and formula metadata are up to date.")
        } catch {
            currentCommandProgress = nil
            errorMessage = error.localizedDescription
            appendLog(.error, "Homebrew update failed", detail: error.localizedDescription)
            isLoading = false
            appendLog(.state, "Idle", detail: "Upgrade all was stopped before package changes began.")
            return
        }

        currentCommandProgress = "Preparing Homebrew upgrade"
        appendLog(.state, "Starting upgrade all", detail: "Upgrading all outdated, unpinned Homebrew packages.")
        appendLog(.command, "Executing command", detail: "brew upgrade --no-ask")

        let progressSessionID = UUID()
        activeProgressSessionID = progressSessionID

        do {
            try await service.upgradeAll(disablesTapTrustChecks: disablesTapTrustChecks) { [weak self] message in
                guard let self, activeProgressSessionID == progressSessionID else { return }
                currentCommandProgress = message
                recordBulkUpgradeProgress(message)
            }
            activeProgressSessionID = nil
            finalizeBulkUpgradeResults()
            appendLog(.success, "Upgrade all completed", detail: "All available package upgrades finished.")
        } catch {
            activeProgressSessionID = nil
            finalizeBulkUpgradeResults(overallErrorMessage: error.localizedDescription)
            currentCommandProgress = nil
            errorMessage = error.localizedDescription
            appendLog(.error, "Upgrade all failed", detail: error.localizedDescription)
            isLoading = false
            appendLog(.state, "Idle", detail: "No package operation is currently running.")
            return
        }

        var cleanupErrorMessage: String?
        if cleanupAfterUpgrade {
            currentCommandProgress = "Cleaning up Homebrew"
            appendLog(.state, "Starting cleanup", detail: "Removing outdated versions and stale cache files.")
            appendLog(.command, "Executing command", detail: "brew cleanup")

            do {
                try await service.cleanup(disablesTapTrustChecks: disablesTapTrustChecks)
                appendLog(.success, "Cleanup completed", detail: "Homebrew cleanup finished.")
            } catch {
                cleanupErrorMessage = error.localizedDescription
                appendLog(.error, "Cleanup failed", detail: error.localizedDescription)
            }
        } else {
            appendLog(.info, "Cleanup skipped", detail: "The cleanup-after-upgrade preference is disabled.")
        }

        currentCommandProgress = "Refreshing installed packages"
        await refresh(from: context)
        currentCommandProgress = nil
        if errorMessage == nil, let cleanupErrorMessage {
            errorMessage = cleanupErrorMessage
        }
    }
    // swiftlint:enable function_body_length

    /// Performs a package-level action through the service and refreshes state.
    ///
    /// - Parameters:
    ///   - action: User-selected package action from the detail pane.
    ///   - package: Package that should receive the action.
    ///   - context: SwiftData model context used by the follow-up refresh.
    func perform(_ action: PackageAction, package: InstalledPackageDTO, context: ModelContext) async {
        if action == .upgrade {
            upgradeResults = [:]
            repairSelectionIfUpgradeFilterIsActive()
        }
        isLoading = true
        errorMessage = nil
        appendLog(.state, "Starting \(action.title.lowercased())", detail: "Package: \(package.name)")
        appendLog(.command, "Executing command", detail: command(for: action, package: package))

        do {
            try await execute(action, package: package)
            if action == .upgrade {
                upgradeResults[package.id] = PackageUpgradeResult(status: .succeeded)
                repairSelectionIfUpgradeFilterIsActive()
            }
            appendLog(.success, "\(action.title) completed", detail: "Refreshing package list after \(package.name).")
            await refresh(from: context)
        } catch {
            if action == .upgrade {
                upgradeResults[package.id] = PackageUpgradeResult(
                    status: .failed,
                    message: error.localizedDescription
                )
                repairSelectionIfUpgradeFilterIsActive()
            }
            errorMessage = error.localizedDescription
            appendLog(.error, "\(action.title) failed", detail: error.localizedDescription)
        }

        isLoading = false
    }

    /// Performs a version-level action through the service and refreshes state.
    ///
    /// - Parameters:
    ///   - action: User-selected action from a version tag menu.
    ///   - package: Package that owns the selected version.
    ///   - version: Version selected by the user.
    ///   - context: SwiftData model context used by the follow-up refresh.
    func perform(
        _ action: PackageVersionAction,
        package: InstalledPackageDTO,
        version: InstalledVersionDTO,
        context: ModelContext
    ) async {
        if action == .update {
            upgradeResults = [:]
            repairSelectionIfUpgradeFilterIsActive()
        }
        isLoading = true
        errorMessage = nil
        appendLog(
            .state,
            "Starting \(action.title.lowercased())",
            detail: "Package: \(package.name), version: \(version.version)"
        )
        appendLog(
            .command,
            "Executing command",
            detail: command(for: action, package: package, version: version)
        )

        do {
            try await execute(action, package: package, version: version)
            if action == .update {
                upgradeResults[package.id] = PackageUpgradeResult(status: .succeeded)
                repairSelectionIfUpgradeFilterIsActive()
            }
            appendLog(
                .success,
                "\(action.title) completed",
                detail: "Refreshing package list after \(package.name) \(version.version)."
            )
            await refresh(from: context)
        } catch {
            if action == .update {
                upgradeResults[package.id] = PackageUpgradeResult(
                    status: .failed,
                    message: error.localizedDescription
                )
                repairSelectionIfUpgradeFilterIsActive()
            }
            errorMessage = error.localizedDescription
            appendLog(.error, "\(action.title) failed", detail: error.localizedDescription)
        }

        isLoading = false
    }

    /// Encodes the current package list into the JSON export payload.
    ///
    /// The data is prepared here instead of inside `FileDocument` so encoding stays
    /// on the main actor with the observable state that owns the package snapshots.
    func prepareExport() {
        appendLog(.state, "Preparing export", detail: "Encoding \(packages.count) packages as JSON.")
        let payload = PackageExportDocumentPayload(exportedAt: .now, packageManager: "homebrew", packages: packages)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        exportData = try? encoder.encode(payload)

        if let exportData {
            appendLog(.success, "Export ready", detail: "Prepared \(exportData.count.formatted()) bytes of JSON.")
        } else {
            appendLog(.error, "Export failed", detail: "The package list could not be encoded as JSON.")
        }
    }

    /// Removes all current log entries.
    func clearLogs() {
        logs.removeAll()
        appendLog(.info, "Logs cleared")
    }

    /// Keeps the selected package pointed at a visible package after filtering or refresh changes.
    func repairSelection() {
        if let selectedPackageID, filteredPackages.contains(where: { $0.id == selectedPackageID }) {
            return
        }

        selectedPackageID = filteredPackages.first?.id
        if let selectedPackageID {
            appendLog(.state, "Selection changed", detail: selectedPackageID)
        } else {
            appendLog(.warning, "No package selected", detail: "The current filter has no visible packages.")
        }
    }

    /// Appends one log row and trims older rows to keep memory bounded.
    func appendLog(_ level: PackageLogLevel, _ title: String, detail: String? = nil) {
        logs.append(PackageLogEntry(level: level, title: title, detail: detail))
        if logs.count > maximumLogCount {
            logs.removeFirst(logs.count - maximumLogCount)
        }
    }

    /// Whether shared state and installed-package constraints allow this command.
    private func canRun(_ command: HomebrewCommand) -> Bool {
        guard isLoading == false else { return false }
        guard let installedName = command.installedPackageName,
              let packageKind = command.packageKind else {
            return true
        }

        let isInstalled = isPackageInstalled(named: installedName, kind: packageKind)
        if command.operation.rejectsInstalledPackage {
            return isInstalled == false
        }
        if command.operation.requiresInstalledPackage {
            return isInstalled
        }
        return true
    }

    /// Adds a streamed command line while keeping the dedicated console bounded.
    private func appendCommandOutput(_ line: String) {
        homebrewCommandOutput.append(line)
        if homebrewCommandOutput.count > maximumCommandOutputLineCount {
            homebrewCommandOutput.removeFirst(homebrewCommandOutput.count - maximumCommandOutputLineCount)
        }
    }

    /// Resets visible command state and returns the output callback identity.
    private func prepareCommand(_ command: HomebrewCommand) -> UUID {
        isLoading = true
        errorMessage = nil
        homebrewCommand = command
        homebrewCommandOutput = []
        homebrewCommandStatus = .running
        currentCommandProgress = String(localized: command.operation.progressTitle)
        appendLog(
            .state,
            String(localized: command.operation.progressTitle),
            detail: command.packageName.map { "Package: \($0)" }
        )
        appendLog(.command, "Executing command", detail: command.displayString)

        let sessionID = UUID()
        activeProgressSessionID = sessionID
        return sessionID
    }

    /// Records cooperative cancellation without presenting it as a failure.
    private func recordCancelledCommand(_ command: HomebrewCommand) {
        activeProgressSessionID = nil
        homebrewCommandStatus = .cancelled
        appendLog(
            .info,
            "Homebrew command cancelled",
            detail: command.displayString
        )
    }

    /// Publishes a failed command to the result, status banner, and log.
    private func recordFailedCommand(_ command: HomebrewCommand, error: any Error) {
        activeProgressSessionID = nil
        errorMessage = error.localizedDescription
        homebrewCommandStatus = .failed(error.localizedDescription)
        appendLog(
            .error,
            "\(String(localized: command.operation.title)) failed",
            detail: error.localizedDescription
        )
    }

    /// Restores shared operation state after a failed or cancelled command.
    private func finishCommand() {
        currentCommandProgress = nil
        isLoading = false
    }

    /// Rebuilds the display collection when package or filter state changes.
    private func recomputeFilteredPackages() {
        let matchingPackages = packages.filter { package in
            let matchesKind = selectedKind == nil || package.kind == selectedKind
            let matchesVersionCount = showsOnlyMultipleVersions == false || package.installedVersions.count > 1
            let matchesOutdated = showsOnlyOutdatedPackages == false || package.isOutdated
            let matchesTapTrust = showsOnlyPackagesFromUntrustedTaps == false
                || untrustedTapNamesByPackageID[package.id]?.isEmpty == false
            let matchesUpgradeStatus = selectedUpgradeStatus == nil
                || upgradeResults[package.id]?.status == selectedUpgradeStatus
            let matchesSearch = searchText.isEmpty
                || package.name.localizedStandardContains(searchText)
                || package.summary.localizedStandardContains(searchText)
            return matchesKind
                && matchesVersionCount
                && matchesOutdated
                && matchesTapTrust
                && matchesUpgradeStatus
                && matchesSearch
        }
        filteredPackages = sortOption.sorted(matchingPackages)
    }

    /// Rebuilds the reverse dependency index when the installed package snapshot changes.
    private func recomputeInstalledFormulaDependents() {
        var dependentsByName: [String: [InstalledFormulaDependent]] = [:]

        for package in packages where package.kind == .formula {
            let runtimeDependencies = Set(package.dependencies)
            let buildOnlyDependencies = Set(package.buildDependencies).subtracting(runtimeDependencies)

            for dependencyName in runtimeDependencies {
                dependentsByName[dependencyName, default: []].append(
                    InstalledFormulaDependent(name: package.name, isBuildOnly: false)
                )
            }

            for dependencyName in buildOnlyDependencies {
                dependentsByName[dependencyName, default: []].append(
                    InstalledFormulaDependent(name: package.name, isBuildOnly: true)
                )
            }
        }

        installedFormulaDependentsByName = dependentsByName.mapValues { dependents in
            dependents.sorted {
                $0.name.localizedStandardCompare($1.name) == .orderedAscending
            }
        }
    }

    /// Builds a package-to-tap lookup so Installed rows do not scan every tap.
    private func rebuildUntrustedPackageIndex() {
        var index: [InstalledPackageDTO.ID: [String]] = [:]

        for tap in taps where tap.isOfficial == false && tap.isTrusted == false {
            for name in tap.formulaNames {
                let packageID = InstalledPackageDTO.identifier(
                    name: HomebrewTap.shortPackageName(from: name),
                    kind: .formula
                )
                index[packageID, default: []].append(tap.name)
            }

            for name in tap.caskTokens {
                let packageID = InstalledPackageDTO.identifier(
                    name: HomebrewTap.shortPackageName(from: name),
                    kind: .cask
                )
                index[packageID, default: []].append(tap.name)
            }
        }

        untrustedTapNamesByPackageID = index.mapValues { tapNames in
            tapNames.sorted { $0.localizedStandardCompare($1) == .orderedAscending }
        }
        recomputeFilteredPackages()
    }

    /// Maps streamed Homebrew progress back to installed package identities.
    private func recordBulkUpgradeProgress(_ message: String) {
        if let packageID = packageID(fromUpgradeProgress: message) {
            activeBulkUpgradePackageID = packageID
            bulkUpgradePackageIDs.insert(packageID)
            return
        }

        guard message.hasPrefix("Error:") else { return }
        let failedPackageID = packageID(mentionedIn: message) ?? activeBulkUpgradePackageID
        if let failedPackageID {
            bulkUpgradePackageIDs.insert(failedPackageID)
            bulkUpgradeFailureMessages[failedPackageID] = message
        }
    }

    /// Publishes package outcomes once the bulk Homebrew command exits.
    private func finalizeBulkUpgradeResults(overallErrorMessage: String? = nil) {
        if let overallErrorMessage,
           bulkUpgradeFailureMessages.isEmpty,
           let activeBulkUpgradePackageID {
            bulkUpgradeFailureMessages[activeBulkUpgradePackageID] = overallErrorMessage
        }

        for packageID in bulkUpgradePackageIDs {
            if let message = bulkUpgradeFailureMessages[packageID] {
                upgradeResults[packageID] = PackageUpgradeResult(status: .failed, message: message)
            } else {
                upgradeResults[packageID] = PackageUpgradeResult(status: .succeeded)
            }
        }

        activeBulkUpgradePackageID = nil
        bulkUpgradePackageIDs = []
        bulkUpgradeFailureMessages = [:]
        repairSelectionIfUpgradeFilterIsActive()
    }

    /// Finds an installed package at the start of an `Upgrading …` progress message.
    private func packageID(fromUpgradeProgress message: String) -> InstalledPackageDTO.ID? {
        let prefix = "Upgrading "
        guard message.hasPrefix(prefix) else { return nil }
        let packageDescription = message.dropFirst(prefix.count)

        return packages
            .sorted { $0.name.count > $1.name.count }
            .first { package in
                packageDescription == package.name
                    || packageDescription.hasPrefix("\(package.name) ")
                    || packageDescription.hasPrefix("\(package.name):")
            }?
            .id
    }

    /// Finds the longest installed package name mentioned in a Homebrew error.
    private func packageID(mentionedIn message: String) -> InstalledPackageDTO.ID? {
        packages
            .sorted { $0.name.count > $1.name.count }
            .first { message.localizedStandardContains($0.name) }?
            .id
    }

    /// Keeps selection aligned when operation results change an active result filter.
    private func repairSelectionIfUpgradeFilterIsActive() {
        guard selectedUpgradeStatus != nil else { return }
        repairSelection()
    }

    /// Reconciles live package snapshots with the SwiftData cache.
    ///
    /// Existing records are updated, new records are inserted, and records missing
    /// from the latest refresh are deleted so the cache mirrors Homebrew state.
    ///
    /// - Parameters:
    ///   - incomingPackages: Live snapshots returned by the package service.
    ///   - context: SwiftData model context to mutate and save.
    private func upsert(_ incomingPackages: [InstalledPackageDTO], in context: ModelContext) throws {
        appendLog(
            .state,
            "Updating local cache",
            detail: "Writing \(incomingPackages.count) package snapshots to SwiftData."
        )
        let existing = try context.fetch(FetchDescriptor<BrewPackage>())
        var existingByID = Dictionary(uniqueKeysWithValues: existing.map { ($0.id, $0) })
        let incomingIDs = Set(incomingPackages.map(\.id))

        for package in incomingPackages {
            if let storedPackage = existingByID[package.id] {
                storedPackage.update(from: package)
            } else {
                let storedPackage = BrewPackage(
                    id: package.id,
                    name: package.name,
                    kind: package.kind,
                    packageSummary: package.summary,
                    homepage: package.homepage,
                    dependencies: package.dependencies,
                    buildDependencies: package.buildDependencies,
                    isOutdated: package.isOutdated,
                    installedOn: package.installedOn,
                    installedSize: package.installedSize,
                    versions: package.installedVersions.map {
                        BrewVersion(
                            version: $0.version,
                            isActive: $0.isActive,
                            installedOn: $0.installedOn
                        )
                    }
                )
                context.insert(storedPackage)
                existingByID[package.id] = storedPackage
            }
        }

        for storedPackage in existing where !incomingIDs.contains(storedPackage.id) {
            context.delete(storedPackage)
        }

        try context.save()
        appendLog(.success, "Local cache saved", detail: "SwiftData now mirrors the latest package list.")
    }

    /// User-facing command string for a package-level action.
    private func command(for action: PackageAction, package: InstalledPackageDTO) -> String {
        switch action {
        case .upgrade:
            "brew upgrade \(package.name)"
        case .reinstall:
            "brew reinstall \(package.name)"
        case .forceReinstall:
            "brew reinstall --force \(package.name)"
        case .delete:
            "brew uninstall \(package.name)"
        }
    }

    /// User-facing command string for a version-level action.
    private func command(
        for action: PackageVersionAction,
        package: InstalledPackageDTO,
        version: InstalledVersionDTO
    ) -> String {
        switch action {
        case .delete:
            "brew uninstall \(package.name)@\(version.version)"
        case .makeActive:
            "brew link --overwrite \(package.name)@\(version.version)"
        case .update:
            "brew upgrade \(package.name)"
        }
    }

    /// Executes a package-level action using the shared Homebrew service.
    private func execute(_ action: PackageAction, package: InstalledPackageDTO) async throws {
        switch action {
        case .upgrade:
            try await service.update(
                packageName: package.name,
                version: nil,
                disablesTapTrustChecks: disablesTapTrustChecks
            )
        case .reinstall:
            try await service.reinstall(
                packageName: package.name,
                force: false,
                disablesTapTrustChecks: disablesTapTrustChecks
            )
        case .forceReinstall:
            try await service.reinstall(
                packageName: package.name,
                force: true,
                disablesTapTrustChecks: disablesTapTrustChecks
            )
        case .delete:
            try await service.delete(
                packageName: package.name,
                disablesTapTrustChecks: disablesTapTrustChecks
            )
        }
    }

    /// Executes a version-level action using the shared Homebrew service.
    private func execute(
        _ action: PackageVersionAction,
        package: InstalledPackageDTO,
        version: InstalledVersionDTO
    ) async throws {
        switch action {
        case .delete:
            try await service.deleteVersion(
                packageName: package.name,
                version: version.version,
                disablesTapTrustChecks: disablesTapTrustChecks
            )
        case .makeActive:
            try await service.makeVersionActive(
                packageName: package.name,
                version: version.version,
                disablesTapTrustChecks: disablesTapTrustChecks
            )
        case .update:
            try await service.update(
                packageName: package.name,
                version: version.version,
                disablesTapTrustChecks: disablesTapTrustChecks
            )
        }
    }

}

extension PackageLibrary {
    /// Refreshes installed taps and rebuilds the packages they contribute to search.
    func refreshTaps() async {
        guard isLoadingTaps == false, isLoading == false else { return }

        isLoadingTaps = true
        tapErrorMessage = nil
        tapOperationMessage = String(localized: "Loading installed taps")
        appendLog(
            .state,
            "Refreshing Homebrew taps",
            detail: "Fetching installed taps, formulae, and casks from Homebrew."
        )
        appendLog(.command, "Executing command", detail: "brew tap-info --installed --json")
        defer { finishTapOperation() }

        do {
            try await reloadTaps()
            appendLog(
                .success,
                "Homebrew taps refreshed",
                detail: "Found \(taps.count) installed taps and \(tappedCatalogItems.count) tapped packages."
            )
        } catch is CancellationError {
            appendLog(.info, "Tap refresh cancelled")
        } catch {
            tapErrorMessage = error.localizedDescription
            appendLog(.error, "Tap refresh failed", detail: error.localizedDescription)
        }
    }

    /// Adds a validated tap and refreshes its searchable formula names.
    ///
    /// - Parameter input: User-entered tap name in `user/repository` form.
    /// - Returns: Whether the tap was added and the local tap snapshot refreshed.
    @discardableResult
    func addTap(named input: String) async -> Bool {
        guard let tapName = HomebrewTap.normalizedName(input) else {
            tapErrorMessage = String(localized: "Enter a tap name in user/repository format.")
            return false
        }
        guard taps.contains(where: { $0.name == tapName }) == false else {
            tapErrorMessage = String(localized: "This tap is already installed.")
            return false
        }
        guard isLoadingTaps == false, isLoading == false else { return false }

        isLoadingTaps = true
        tapErrorMessage = nil
        tapOperationMessage = String(localized: "Adding \(tapName)")
        appendLog(.state, "Adding Homebrew tap", detail: "Tap: \(tapName)")
        appendLog(.command, "Executing command", detail: "brew tap \(tapName)")
        defer { finishTapOperation() }

        do {
            try await service.addTap(name: tapName, disablesTapTrustChecks: disablesTapTrustChecks)
            appendLog(.success, "Homebrew tap added", detail: "Refreshing packages from \(tapName).")
            try await reloadTaps()
            return true
        } catch is CancellationError {
            appendLog(.info, "Tap addition cancelled", detail: "Tap: \(tapName)")
            return false
        } catch {
            tapErrorMessage = error.localizedDescription
            appendLog(.error, "Tap addition failed", detail: error.localizedDescription)
            return false
        }
    }

    /// Removes a tap and removes its packages from search.
    ///
    /// - Parameter tap: Installed tap selected by the user.
    @discardableResult
    func removeTap(_ tap: HomebrewTap) async -> Bool {
        guard isLoadingTaps == false, isLoading == false else { return false }

        isLoadingTaps = true
        tapErrorMessage = nil
        tapOperationMessage = String(localized: "Removing \(tap.name)")
        appendLog(.state, "Removing Homebrew tap", detail: "Tap: \(tap.name)")
        appendLog(.command, "Executing command", detail: "brew untap \(tap.name)")
        defer { finishTapOperation() }

        do {
            try await service.removeTap(name: tap.name, disablesTapTrustChecks: disablesTapTrustChecks)
            appendLog(
                .success,
                "Homebrew tap removed",
                detail: "Refreshing installed taps after removing \(tap.name)."
            )
            try await reloadTaps()
            return true
        } catch is CancellationError {
            appendLog(.info, "Tap removal cancelled", detail: "Tap: \(tap.name)")
            return false
        } catch {
            tapErrorMessage = error.localizedDescription
            appendLog(.error, "Tap removal failed", detail: error.localizedDescription)
            return false
        }
    }

    /// Changes whether Homebrew trusts an installed tap as a whole.
    ///
    /// - Parameters:
    ///   - tap: Installed non-official tap selected by the user.
    ///   - shouldTrust: Whether every current and future item in the tap should be trusted.
    /// - Returns: Whether Homebrew changed the trust entry and refreshed tap state.
    @discardableResult
    func setTapTrust(_ tap: HomebrewTap, shouldTrust: Bool) async -> Bool {
        guard tap.isOfficial == false else {
            tapErrorMessage = String(localized: "Official Homebrew taps are always trusted.")
            return false
        }
        guard tap.isTrusted != shouldTrust else { return true }
        guard isLoadingTaps == false, isLoading == false else { return false }

        isLoadingTaps = true
        tapErrorMessage = nil
        tapOperationMessage = shouldTrust
            ? String(localized: "Trusting \(tap.name)")
            : String(localized: "Stopping trust for \(tap.name)")
        let action = shouldTrust
            ? String(localized: "Trusting Homebrew tap")
            : String(localized: "Untrusting Homebrew tap")
        let command = shouldTrust ? "brew trust --tap \(tap.name)" : "brew untrust --tap \(tap.name)"
        appendLog(.state, action, detail: "Tap: \(tap.name)")
        appendLog(.command, "Executing command", detail: command)
        defer { finishTapOperation() }

        do {
            if shouldTrust {
                try await service.trustTap(
                    name: tap.name,
                    disablesTapTrustChecks: disablesTapTrustChecks
                )
            } else {
                try await service.untrustTap(
                    name: tap.name,
                    disablesTapTrustChecks: disablesTapTrustChecks
                )
            }
            appendLog(
                .success,
                shouldTrust ? "Homebrew tap trusted" : "Homebrew tap untrusted",
                detail: "Refreshing trust status for \(tap.name)."
            )
            try await reloadTaps()
            return true
        } catch is CancellationError {
            appendLog(.info, "Tap trust change cancelled", detail: "Tap: \(tap.name)")
            return false
        } catch {
            tapErrorMessage = error.localizedDescription
            appendLog(.error, "Tap trust change failed", detail: error.localizedDescription)
            return false
        }
    }

    /// Replaces tap state and prepares a stable package array for search.
    private func reloadTaps() async throws {
        let incomingTaps = try await service.installedTaps(disablesTapTrustChecks: disablesTapTrustChecks)
        try Task.checkCancellation()
        taps = incomingTaps
        tappedCatalogItems = incomingTaps
            .flatMap(\.catalogItems)
            .sorted { $0.fullName.localizedStandardCompare($1.fullName) == .orderedAscending }
    }

    /// Returns tap operation state to idle after success, failure, or cancellation.
    private func finishTapOperation() {
        tapOperationMessage = nil
        isLoadingTaps = false
    }
}

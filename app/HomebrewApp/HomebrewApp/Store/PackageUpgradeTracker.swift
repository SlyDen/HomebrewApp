import Foundation

/// Collects one command's outcomes without changing the visible list while it runs.
@MainActor
final class PackageUpgradeTracker {
    private let packageIDs: [String: InstalledPackageDTO.ID]
    private var activeID: InstalledPackageDTO.ID?
    private var attempted: Set<InstalledPackageDTO.ID> = []
    private var issues: [InstalledPackageDTO.ID: PackageUpgradeResult] = [:]

    /// A targeted upgrade may complete without printing an "Upgrading" line.
    init(target: InstalledPackageDTO) {
        packageIDs = [:]
        activeID = target.id
        attempted.insert(target.id)
    }

    init(packages: [InstalledPackageDTO]) {
        packageIDs = Dictionary(packages.map { ($0.name, $0.id) }, uniquingKeysWith: { first, _ in first })
    }

    func record(_ message: String) {
        if message.hasPrefix("Upgrading ") {
            // Third-party taps can print user/repository/name instead of the short token.
            let description = message.dropFirst("Upgrading ".count)
            let token = description.prefix { !$0.isWhitespace && $0 != ":" }
            guard let name = token.split(separator: "/").last,
                  let packageID = packageIDs[String(name)] else { return }
            activeID = packageID
            attempted.insert(packageID)
            return
        }

        let isError = message.hasPrefix("Error:")
        guard isError || message.hasPrefix("Warning:") else { return }
        // Output from stderr can arrive after the next package starts on stdout.
        let tokens = message.split { !$0.isLetter && !$0.isNumber && !"-_@.+".contains($0) }
        let namedID = tokens.dropFirst().lazy.compactMap { self.packageIDs[String($0)] }.first
        guard let packageID = namedID ?? activeID, issues[packageID]?.status != .failed else { return }
        attempted.insert(packageID)
        issues[packageID] = PackageUpgradeResult(status: isError ? .failed : .warning, message: message)
    }

    /// A nonzero exit without a package-specific error belongs to the active package.
    func results(error: (any Error)? = nil) -> [InstalledPackageDTO.ID: PackageUpgradeResult] {
        var results = issues
        if let error, let activeID, !issues.values.contains(where: { $0.status == .failed }) {
            results[activeID] = PackageUpgradeResult(status: .failed, message: error.localizedDescription)
        }
        for packageID in attempted where results[packageID] == nil {
            results[packageID] = PackageUpgradeResult(status: .succeeded)
        }
        return results
    }
}

import Foundation

/// Decodable package identities returned by `brew outdated --json=v2`.
nonisolated struct BrewOutdatedResponse: Decodable, Sendable {
    /// Minimal formula or cask entry needed to match an installed package.
    nonisolated struct Entry: Decodable, Sendable {
        let name: String
    }

    let formulae: [Entry]
    let casks: [Entry]

    /// Returns whether the dedicated Homebrew outdated query includes a package.
    ///
    /// Third-party formulae can be reported with a tap-qualified name while the
    /// installed-package response uses the short name, so both forms are matched.
    func contains(name: String, kind: ManagedPackageKind) -> Bool {
        let entries = switch kind {
        case .formula: formulae
        case .cask: casks
        }

        return entries.contains { entry in
            entry.name == name || entry.name.split(separator: "/").last.map(String.init) == name
        }
    }
}

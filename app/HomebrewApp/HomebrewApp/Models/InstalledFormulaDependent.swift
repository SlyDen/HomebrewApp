import Foundation

/// One installed formula that declares another formula as a dependency.
struct InstalledFormulaDependent: Hashable, Identifiable, Sendable {
    /// Formula name used for stable list identity and package navigation.
    nonisolated var id: String { name }

    /// Installed formula name.
    let name: String

    /// Whether the relationship exists only while building the formula from source.
    let isBuildOnly: Bool
}

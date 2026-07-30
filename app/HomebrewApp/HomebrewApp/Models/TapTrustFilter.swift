import Foundation

/// Trust-status categories available in the dedicated tap-trust panel.
enum TapTrustFilter: CaseIterable, Equatable, Identifiable, Sendable {
    case all
    case official
    case trusted
    case untrusted

    /// Stable identity for SwiftUI filter controls.
    var id: Self { self }

    /// Localized label displayed by the trust-status picker.
    var title: LocalizedStringResource {
        switch self {
        case .all:
            "All"
        case .official:
            "Official"
        case .trusted:
            "Trusted"
        case .untrusted:
            "Untrusted"
        }
    }

    /// Returns whether a tap belongs to this status category.
    func includes(_ tap: HomebrewTap) -> Bool {
        switch self {
        case .all:
            true
        case .official:
            tap.isOfficial
        case .trusted:
            tap.isOfficial == false && tap.isTrusted
        case .untrusted:
            tap.isOfficial == false && tap.isTrusted == false
        }
    }
}

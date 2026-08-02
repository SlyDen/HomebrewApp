import Foundation
import Observation

/// Prepared state for searching and filtering installed taps by trust status.
@MainActor
@Observable
final class TapTrustPanelModel {
    private var taps: [HomebrewTap] = []

    /// Search text matched against canonical tap names and package names.
    var searchText = "" {
        didSet { recomputeVisibleTaps() }
    }

    /// Status category currently shown in the panel.
    var filter: TapTrustFilter = .all {
        didSet { recomputeVisibleTaps() }
    }

    /// Taps matching the current search and status filter.
    private(set) var visibleTaps: [HomebrewTap] = []

    /// Number of installed taps maintained by Homebrew.
    private(set) var officialCount = 0

    /// Number of non-official taps trusted as a whole.
    private(set) var trustedCount = 0

    /// Number of non-official taps not trusted as a whole.
    private(set) var untrustedCount = 0

    /// Total installed tap count before search and filtering.
    var totalCount: Int {
        officialCount + trustedCount + untrustedCount
    }

    /// Replaces the installed tap snapshot and prepares summary and list state.
    func replaceTaps(_ incomingTaps: [HomebrewTap]) {
        taps = incomingTaps.sorted {
            $0.name.localizedStandardCompare($1.name) == .orderedAscending
        }
        officialCount = taps.count(where: \.isOfficial)
        trustedCount = taps.count { $0.isOfficial == false && $0.isTrusted }
        untrustedCount = taps.count { $0.isOfficial == false && $0.isTrusted == false }
        recomputeVisibleTaps()
    }

    /// Rebuilds visible rows only when the snapshot, filter, or query changes.
    private func recomputeVisibleTaps() {
        visibleTaps = taps.filter { tap in
            let matchesSearch = searchText.isEmpty
                || tap.name.localizedStandardContains(searchText)
                || tap.formulaNames.contains { $0.localizedStandardContains(searchText) }
                || tap.caskTokens.contains { $0.localizedStandardContains(searchText) }
            return filter.includes(tap)
                && matchesSearch
        }
    }
}

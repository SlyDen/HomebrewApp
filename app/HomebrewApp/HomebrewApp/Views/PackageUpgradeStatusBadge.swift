import SwiftUI

/// Compact accessible icon describing the latest upgrade result for a package row.
struct PackageUpgradeStatusBadge: View {
    /// Upgrade result rendered by this badge.
    let result: PackageUpgradeResult

    /// Badge color associated with the result state.
    private var color: Color {
        switch result.status {
        case .succeeded: .green
        case .warning: .orange
        case .failed: .red
        }
    }

    /// Status icon and assistive description.
    var body: some View {
        Image(systemName: result.status.systemImage)
            .symbolRenderingMode(.hierarchical)
            .foregroundStyle(color)
            .accessibilityLabel(Text(result.status.title))
            .help(helpText)
    }

    /// Tooltip text with warning or error details when Homebrew supplied them.
    private var helpText: String {
        guard let message = result.message else { return String(localized: result.status.title) }
        return String(localized: "\(result.status.title) — \(message)")
    }
}

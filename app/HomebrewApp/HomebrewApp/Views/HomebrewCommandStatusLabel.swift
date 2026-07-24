import SwiftUI

/// Accessible theme-aware status label for an allowed Homebrew command.
struct HomebrewCommandStatusLabel: View {
    @Environment(\.appAppearancePreference) private var appearancePreference
    let operation: HomebrewCommandOperation
    let status: HomebrewCommandStatus

    /// Icon, title, and semantic color for the current result.
    var body: some View {
        switch status {
        case .idle:
            EmptyView()
        case .running:
            Label(operation.progressTitle, systemImage: "progress.indicator")
                .foregroundStyle(appearancePreference.palette.accent)
        case .succeeded:
            Label(operation.completionTitle, systemImage: "checkmark.circle.fill")
                .foregroundStyle(appearancePreference.palette.primaryLine)
        case .cancelled:
            Label("Command cancelled", systemImage: "stop.circle")
                .foregroundStyle(.secondary)
        case .failed(let message):
            Label(message, systemImage: "exclamationmark.triangle.fill")
                .foregroundStyle(.red)
        }
    }
}

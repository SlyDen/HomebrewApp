import SwiftUI

/// Animated empty-list state shown while Homebrew is producing a fresh package snapshot.
struct PackageListLoadingView: View {
    /// Current operation detail supplied by the package library.
    let progressText: String?

    /// Loading state with a native indeterminate progress indicator.
    var body: some View {
        ContentUnavailableView {
            Label("Updating Package List", systemImage: "shippingbox")
        } description: {
            Text(progressText ?? "Waiting for Homebrew to return package information.")
                .contentTransition(.opacity)
        } actions: {
            ProgressView()
                .controlSize(.regular)
                .accessibilityLabel("Updating package list")
                .accessibilityValue(progressText ?? "Waiting for Homebrew")
        }
    }
}

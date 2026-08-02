import SwiftUI

/// Compact warning shown when an installed package comes from an untrusted tap.
struct PackageTrustWarning: View {
    let tapNames: [String]

    /// Warning icon with a tap-specific tooltip and accessibility label.
    var body: some View {
        Image(systemName: "exclamationmark.shield.fill")
            .symbolRenderingMode(.hierarchical)
            .foregroundStyle(.orange)
            .help("From untrusted tap: \(tapNames.formatted())")
            .accessibilityLabel("Package from untrusted tap: \(tapNames.formatted())")
    }
}

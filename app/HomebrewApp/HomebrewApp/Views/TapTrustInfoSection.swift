import SwiftUI

/// Security guidance for Homebrew 6 whole-tap trust.
struct TapTrustInfoSection: View {
    let disablesTapTrustChecks: Bool

    /// Explains Homebrew's default policy and calls out the unsafe override.
    var body: some View {
        Section("Tap Trust") {
            Text(
                """
                Homebrew 6 requires explicit trust for non-official taps. \
                Prefer installing a fully qualified package when you only need one item.
                """
            )
            .foregroundStyle(.secondary)

            if disablesTapTrustChecks {
                Label(
                    """
                    Tap trust checks are disabled in Settings. \
                    Homebrew may load code from every installed tap.
                    """,
                    systemImage: "exclamationmark.triangle.fill"
                )
                .foregroundStyle(.orange)
            }
        }
    }
}

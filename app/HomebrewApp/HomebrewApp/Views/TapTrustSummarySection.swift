import SwiftUI

/// Installed tap counts grouped by effective whole-tap trust status.
struct TapTrustSummarySection: View {
    let officialCount: Int
    let trustedCount: Int
    let untrustedCount: Int

    /// Status overview displayed above the trust controls.
    var body: some View {
        Section("Overview") {
            LabeledContent {
                Text(officialCount, format: .number)
            } label: {
                Label("Official", systemImage: "checkmark.seal.fill")
                    .foregroundStyle(.blue)
            }

            LabeledContent {
                Text(trustedCount, format: .number)
            } label: {
                Label("Trusted", systemImage: "checkmark.shield.fill")
                    .foregroundStyle(.green)
            }

            LabeledContent {
                Text(untrustedCount, format: .number)
            } label: {
                Label("Untrusted", systemImage: "shield.slash.fill")
                    .foregroundStyle(.orange)
            }
        }
    }
}

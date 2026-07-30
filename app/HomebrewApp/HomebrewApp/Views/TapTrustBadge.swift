import SwiftUI

/// Explicit trust status for one installed Homebrew tap.
struct TapTrustBadge: View {
    let isOfficial: Bool
    let isTrusted: Bool

    /// Homebrew's effective whole-tap trust state.
    var body: some View {
        if isOfficial {
            Label("Official", systemImage: "checkmark.seal.fill")
                .foregroundStyle(.blue)
                .help("Official Homebrew taps are always trusted")
        } else if isTrusted {
            Label("Trusted", systemImage: "checkmark.shield.fill")
                .foregroundStyle(.green)
                .help("Every current and future item in this tap is trusted")
        } else {
            Label("Untrusted", systemImage: "shield.slash.fill")
                .foregroundStyle(.orange)
                .help("This tap is not trusted as a whole")
        }
    }
}

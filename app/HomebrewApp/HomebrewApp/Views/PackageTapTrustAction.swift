import SwiftUI

/// Confirmed whole-tap trust action shown for a package from an untrusted tap.
struct PackageTapTrustAction: View {
    let tap: HomebrewTap
    @Bindable var library: PackageLibrary
    @State private var isConfirmationPresented = false

    /// Trust action with the same whole-tap risk confirmation as tap management.
    var body: some View {
        Button("Trust Tap \(tap.name)…", systemImage: "checkmark.shield") {
            isConfirmationPresented = true
        }
        .disabled(library.isLoading || library.isLoadingTaps)
        .confirmationDialog(
            "Trust Entire \(tap.name) Tap?",
            isPresented: $isConfirmationPresented
        ) {
            Button("Trust Entire \(tap.name) Tap") {
                Task {
                    await library.setTapTrust(tap, shouldTrust: true)
                }
            }
        } message: {
            Text(
                """
                Every current and future formula, cask, and command in this tap may run code \
                with your user privileges. Trust the whole tap only if you accept that risk.
                """
            )
        }
    }
}

import SwiftUI

/// Dedicated panel for reviewing and changing whole-tap trust.
struct TapTrustManagementView: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable var library: PackageLibrary
    let isHomebrewProviderEnabled: Bool
    let onShowInstalledPackage: (String, ManagedPackageKind) -> Bool
    @State private var model = TapTrustPanelModel()
    @State private var pendingTrustChange: HomebrewTap?
    @State private var isTrustConfirmationPresented = false

    /// Searchable trust-status panel with explicit security confirmation.
    var body: some View {
        NavigationStack {
            List {
                TapTrustInfoSection(disablesTapTrustChecks: library.disablesTapTrustChecks)

                TapTrustSummarySection(
                    officialCount: model.officialCount,
                    trustedCount: model.trustedCount,
                    untrustedCount: model.untrustedCount
                )

                TapTrustFilterSection(model: model)

                TapTrustListSection(
                    taps: model.visibleTaps,
                    totalTapCount: model.totalCount,
                    isHomebrewProviderEnabled: isHomebrewProviderEnabled,
                    isLoading: library.isLoadingTaps,
                    installedPackageIDs: Set(library.packages.map(\.id)),
                    onTrustChange: requestTrustChange,
                    onShowInstalledPackage: showInstalledPackage
                )
            }
            .navigationTitle("Tap Trust")
            .searchable(text: $model.searchText, prompt: "Search taps and packages")
            .safeAreaInset(edge: .bottom) {
                if library.isLoadingTaps || library.tapErrorMessage != nil {
                    TapStatusBar(
                        operationMessage: library.tapOperationMessage,
                        errorMessage: library.tapErrorMessage,
                        isLoading: library.isLoadingTaps,
                        onDismissError: { library.tapErrorMessage = nil }
                    )
                }
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close", action: dismiss.callAsFunction)
                }

                ToolbarItem {
                    Button("Refresh Trust Status", systemImage: "arrow.clockwise") {
                        refreshTaps()
                    }
                    .disabled(
                        isHomebrewProviderEnabled == false
                            || library.isLoadingTaps
                            || library.isLoading
                    )
                }
            }
        }
        .frame(minWidth: 760, idealWidth: 900, minHeight: 600, idealHeight: 720)
        .task {
            model.replaceTaps(library.taps)
            guard isHomebrewProviderEnabled else { return }
            await library.refreshTaps()
            model.replaceTaps(library.taps)
        }
        .confirmationDialog(
            "Change Whole-Tap Trust?",
            isPresented: $isTrustConfirmationPresented,
            presenting: pendingTrustChange
        ) { tap in
            if tap.isTrusted {
                Button("Stop Trusting \(tap.name)") {
                    setTrust(for: tap, shouldTrust: false)
                }
            } else {
                Button("Trust Entire \(tap.name) Tap") {
                    setTrust(for: tap, shouldTrust: true)
                }
            }
        } message: { tap in
            if tap.isTrusted {
                Text(
                    """
                    Homebrew will no longer trust this tap as a whole. \
                    Formulae, casks, and commands trusted individually remain trusted.
                    """
                )
            } else {
                Text(
                    """
                    Every current and future formula, cask, and command in this tap may run code \
                    with your user privileges. Trust the whole tap only if you accept that risk.
                    """
                )
            }
        }
    }

    /// Stages a whole-tap trust change for an explicit security confirmation.
    private func requestTrustChange(_ tap: HomebrewTap) {
        pendingTrustChange = tap
        isTrustConfirmationPresented = true
    }

    /// Closes the panel after the root view accepts an installed-package selection.
    private func showInstalledPackage(named name: String, kind: ManagedPackageKind) {
        if onShowInstalledPackage(name, kind) {
            dismiss()
        }
    }

    /// Refreshes installed tap status and updates the panel snapshot.
    private func refreshTaps() {
        Task {
            await library.refreshTaps()
            model.replaceTaps(library.taps)
        }
    }

    /// Applies one confirmed whole-tap trust change and refreshes visible state.
    private func setTrust(for tap: HomebrewTap, shouldTrust: Bool) {
        Task {
            await library.setTapTrust(tap, shouldTrust: shouldTrust)
            model.replaceTaps(library.taps)
        }
    }
}

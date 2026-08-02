import SwiftUI

/// Trust-focused installed tap list with provider, loading, and filter empty states.
struct TapTrustListSection: View {
    let taps: [HomebrewTap]
    let totalTapCount: Int
    let isHomebrewProviderEnabled: Bool
    let isLoading: Bool
    let installedPackageIDs: Set<InstalledPackageDTO.ID>
    let onTrustChange: (HomebrewTap) -> Void
    let onShowInstalledPackage: (String, ManagedPackageKind) -> Void

    /// Stable rows for taps matching the panel's status and search filters.
    var body: some View {
        Section("Installed Taps") {
            if isHomebrewProviderEnabled == false {
                Label("Enable the Homebrew provider in Settings to manage tap trust.", systemImage: "shippingbox")
                    .foregroundStyle(.secondary)
            } else if taps.isEmpty && isLoading {
                HStack {
                    ProgressView()
                        .controlSize(.small)
                    Text("Loading tap trust status")
                        .foregroundStyle(.secondary)
                }
            } else if totalTapCount == 0 {
                Label("No taps are installed.", systemImage: "tray")
                    .foregroundStyle(.secondary)
            } else if taps.isEmpty {
                Label("No taps match the current filters.", systemImage: "line.3.horizontal.decrease.circle")
                    .foregroundStyle(.secondary)
            } else {
                ForEach(taps) { tap in
                    TapTrustRow(
                        tap: tap,
                        isBusy: isLoading,
                        installedPackageIDs: installedPackageIDs,
                        onTrustChange: { onTrustChange(tap) },
                        onShowInstalledPackage: onShowInstalledPackage
                    )
                }
            }
        }
    }
}

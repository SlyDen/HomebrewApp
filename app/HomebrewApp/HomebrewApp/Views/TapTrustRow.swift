import SwiftUI

/// One installed tap with its trust status and available whole-tap action.
struct TapTrustRow: View {
    let tap: HomebrewTap
    let isBusy: Bool
    let installedPackageIDs: Set<InstalledPackageDTO.ID>
    let onTrustChange: () -> Void
    let onShowInstalledPackage: (String, ManagedPackageKind) -> Void

    /// Trust-focused row with a package disclosure and visible, labeled action.
    var body: some View {
        VStack(alignment: .leading) {
            HStack {
                VStack(alignment: .leading) {
                    Text(tap.name)
                        .font(.headline)

                    if tap.isOfficial {
                        Text("Trust is managed by Homebrew.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Spacer(minLength: 0)

                TapTrustBadge(
                    isOfficial: tap.isOfficial,
                    isTrusted: tap.isTrusted
                )

                if tap.isOfficial == false {
                    if tap.isTrusted {
                        Button("Untrust", systemImage: "shield.slash", action: onTrustChange)
                            .disabled(isBusy)
                    } else {
                        Button("Trust", systemImage: "checkmark.shield", action: onTrustChange)
                            .buttonStyle(.borderedProminent)
                            .disabled(isBusy)
                    }
                }
            }

            TapTrustPackageList(
                formulaNames: tap.formulaNames,
                caskNames: tap.caskTokens,
                installedPackageIDs: installedPackageIDs,
                onShowInstalledPackage: onShowInstalledPackage
            )
        }
    }
}

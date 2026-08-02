import SwiftUI

/// One package-kind heading and its names inside a tap disclosure.
struct TapTrustPackageKindSection: View {
    let title: LocalizedStringResource
    let systemImage: String
    let packageNames: [String]
    let kind: ManagedPackageKind
    let installedPackageIDs: Set<InstalledPackageDTO.ID>
    let onShowInstalledPackage: (String, ManagedPackageKind) -> Void

    /// Stable package rows beneath a localized kind heading.
    var body: some View {
        VStack(alignment: .leading) {
            Label(title, systemImage: systemImage)
                .font(.caption)
                .bold()

            ForEach(packageNames, id: \.self) { packageName in
                let shortName = HomebrewTap.shortPackageName(from: packageName)
                TapTrustPackageNameRow(
                    name: shortName,
                    fullName: packageName,
                    kind: kind,
                    isInstalled: installedPackageIDs.contains(
                        InstalledPackageDTO.identifier(name: shortName, kind: kind)
                    ),
                    onShowInstalledPackage: onShowInstalledPackage
                )
            }
        }
    }
}

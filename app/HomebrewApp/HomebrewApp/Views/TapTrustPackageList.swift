import SwiftUI

/// Expandable formula and cask names contributed by one installed tap.
struct TapTrustPackageList: View {
    let formulaNames: [String]
    let caskNames: [String]
    let installedPackageIDs: Set<InstalledPackageDTO.ID>
    let onShowInstalledPackage: (String, ManagedPackageKind) -> Void
    @State private var isExpanded = false

    /// An explicit package-list control and its lazily disclosed name sections.
    var body: some View {
        let packageCount = formulaNames.count + caskNames.count

        VStack(alignment: .leading) {
            Button {
                isExpanded.toggle()
            } label: {
                Label {
                    if packageCount == 1 {
                        Text(isExpanded ? "Hide 1 package" : "Show 1 package")
                    } else {
                        Text(isExpanded ? "Hide \(packageCount) packages" : "Show \(packageCount) packages")
                    }
                } icon: {
                    Image(systemName: isExpanded ? "chevron.down" : "chevron.right")
                }
            }
            .buttonStyle(.borderless)
            .font(.caption)
            .foregroundStyle(.secondary)

            if formulaNames.isEmpty == false {
                if isExpanded {
                    TapTrustPackageKindSection(
                        title: "Formulae",
                        systemImage: "shippingbox",
                        packageNames: formulaNames,
                        kind: .formula,
                        installedPackageIDs: installedPackageIDs,
                        onShowInstalledPackage: onShowInstalledPackage
                    )
                }
            }

            if caskNames.isEmpty == false {
                if isExpanded {
                    TapTrustPackageKindSection(
                        title: "Casks",
                        systemImage: "macwindow",
                        packageNames: caskNames,
                        kind: .cask,
                        installedPackageIDs: installedPackageIDs,
                        onShowInstalledPackage: onShowInstalledPackage
                    )
                }
            }
        }
    }
}

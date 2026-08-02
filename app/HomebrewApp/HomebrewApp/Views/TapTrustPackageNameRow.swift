import SwiftUI

/// One tap package name, linking to Installed when that package is present.
struct TapTrustPackageNameRow: View {
    let name: String
    let fullName: String
    let kind: ManagedPackageKind
    let isInstalled: Bool
    let onShowInstalledPackage: (String, ManagedPackageKind) -> Void

    /// Installed packages are actionable; unavailable catalog entries remain selectable text.
    var body: some View {
        HStack {
            if isInstalled {
                Button {
                    onShowInstalledPackage(name, kind)
                } label: {
                    Label(name, systemImage: "arrow.right.circle")
                }
                .buttonStyle(.borderless)
                .help("Show \(fullName) in Installed")
                .accessibilityLabel("Show \(name) in Installed")
            } else {
                Text(name)
                    .textSelection(.enabled)
                    .help(fullName)
            }
        }
        .font(.caption.monospaced())
    }
}

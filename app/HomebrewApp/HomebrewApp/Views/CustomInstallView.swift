import SwiftUI

/// Guided sidebar destination for installing one formula or cask with options.
struct CustomInstallView: View {
    @Environment(\.appAppearancePreference) private var appearancePreference
    @Bindable var library: PackageLibrary
    let isHomebrewProviderEnabled: Bool
    let disablesTapTrustChecks: Bool
    @State private var formModel = HomebrewCommandFormModel()

    /// Concise package-focused install workflow.
    var body: some View {
        NavigationStack {
            HomebrewCommandFormView(
                model: formModel,
                library: library,
                introduction: "Enter one formula or cask and any optional Homebrew install flags.",
                isHomebrewProviderEnabled: isHomebrewProviderEnabled,
                showsCommandPicker: false,
                allowsPackageEditing: true
            )
            .navigationTitle("Custom Install")
        }
        .background(appearancePreference.palette.editor)
        .task {
            library.disablesTapTrustChecks = disablesTapTrustChecks
        }
        .onChange(of: disablesTapTrustChecks) { _, isDisabled in
            library.disablesTapTrustChecks = isDisabled
        }
    }
}

#Preview {
    CustomInstallView(
        library: PackageLibrary(service: MockHomebrewService()),
        isHomebrewProviderEnabled: true,
        disablesTapTrustChecks: false
    )
}

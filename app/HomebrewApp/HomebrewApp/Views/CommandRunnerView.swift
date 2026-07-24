import SwiftUI

/// Advanced sidebar destination constrained to an explicit Homebrew command allow-list.
struct CommandRunnerView: View {
    @Environment(\.appAppearancePreference) private var appearancePreference
    @Bindable var library: PackageLibrary
    let isHomebrewProviderEnabled: Bool
    let disablesTapTrustChecks: Bool
    @State private var formModel = HomebrewCommandFormModel()

    /// Advanced command workflow with the same validated backend as package installs.
    var body: some View {
        NavigationStack {
            HomebrewCommandFormView(
                model: formModel,
                library: library,
                introduction: """
                Choose a supported Homebrew operation and build it from validated native fields. \
                This runner never accepts scripts or arbitrary commands.
                """,
                isHomebrewProviderEnabled: isHomebrewProviderEnabled,
                showsCommandPicker: true,
                allowsPackageEditing: true
            )
            .navigationTitle("Command Runner")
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
    CommandRunnerView(
        library: PackageLibrary(service: MockHomebrewService()),
        isHomebrewProviderEnabled: true,
        disablesTapTrustChecks: false
    )
}

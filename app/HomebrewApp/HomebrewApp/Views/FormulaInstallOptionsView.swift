import SwiftUI

/// Focused Discover sheet for installing a selected package with extra options.
struct FormulaInstallOptionsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.appAppearancePreference) private var appearancePreference
    let formula: FormulaRegistryFormula
    let isHomebrewProviderEnabled: Bool
    @Bindable var library: PackageLibrary
    @State private var formModel: HomebrewCommandFormModel

    /// Creates a form fixed to the fully qualified Discover package identity.
    init(
        formula: FormulaRegistryFormula,
        isHomebrewProviderEnabled: Bool,
        library: PackageLibrary
    ) {
        self.formula = formula
        self.isHomebrewProviderEnabled = isHomebrewProviderEnabled
        self.library = library
        _formModel = State(
            initialValue: HomebrewCommandFormModel(
                packageName: formula.fullName,
                kind: formula.kind
            )
        )
    }

    /// Package-focused options form and sheet dismissal control.
    var body: some View {
        NavigationStack {
            HomebrewCommandFormView(
                model: formModel,
                library: library,
                introduction: "Add Homebrew install options for this package, review the command, then run it.",
                isHomebrewProviderEnabled: isHomebrewProviderEnabled,
                showsCommandPicker: false,
                allowsPackageEditing: false
            )
            .navigationTitle("Install with Options")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        dismiss()
                    }
                    .disabled(library.homebrewCommandStatus == .running)
                }
            }
        }
        .background(appearancePreference.palette.editor)
        .tint(appearancePreference.palette.accent)
    }
}

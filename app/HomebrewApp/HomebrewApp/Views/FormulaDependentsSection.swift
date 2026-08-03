import SwiftUI

/// Installed formulae that declare the selected formula as a dependency.
struct FormulaDependentsSection: View {
    let dependents: [InstalledFormulaDependent]
    let onSelectDependent: (String) -> Void

    var body: some View {
        Section("Installed Dependents") {
            ForEach(dependents) { dependent in
                FormulaRelationshipRow(
                    name: dependent.name,
                    systemImage: dependent.isBuildOnly ? "hammer" : "shippingbox",
                    usesSecondaryStyle: dependent.isBuildOnly,
                    isNavigable: true,
                    onSelect: onSelectDependent
                )
            }
        }
    }
}

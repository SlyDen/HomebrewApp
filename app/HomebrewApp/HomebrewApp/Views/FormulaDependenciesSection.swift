import SwiftUI

/// Runtime and build dependencies declared by a formula.
struct FormulaDependenciesSection: View {
    let dependencies: [String]
    let buildDependencies: [String]
    let isDependencyNavigable: (String) -> Bool
    let onSelectDependency: (String) -> Void

    init(
        dependencies: [String],
        buildDependencies: [String],
        isDependencyNavigable: @escaping (String) -> Bool = { _ in false },
        onSelectDependency: @escaping (String) -> Void = { _ in }
    ) {
        self.dependencies = dependencies
        self.buildDependencies = buildDependencies
        self.isDependencyNavigable = isDependencyNavigable
        self.onSelectDependency = onSelectDependency
    }

    /// Dependency lists with distinct runtime and build labels.
    var body: some View {
        Section("Dependencies") {
            ForEach(dependencies, id: \.self) { dependency in
                FormulaRelationshipRow(
                    name: dependency,
                    systemImage: "shippingbox",
                    usesSecondaryStyle: false,
                    isNavigable: isDependencyNavigable(dependency),
                    onSelect: onSelectDependency
                )
            }

            ForEach(buildDependencies, id: \.self) { dependency in
                FormulaRelationshipRow(
                    name: dependency,
                    systemImage: "hammer",
                    usesSecondaryStyle: true,
                    isNavigable: isDependencyNavigable(dependency),
                    onSelect: onSelectDependency
                )
            }
        }
    }
}

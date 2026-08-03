import SwiftUI

/// One formula relationship, optionally acting as a package-navigation control.
struct FormulaRelationshipRow: View {
    let name: String
    let systemImage: String
    let usesSecondaryStyle: Bool
    let isNavigable: Bool
    let onSelect: (String) -> Void

    var body: some View {
        Group {
            if isNavigable {
                Button {
                    onSelect(name)
                } label: {
                    HStack {
                        Label(name, systemImage: systemImage)
                        Spacer()
                        Image(systemName: "chevron.forward")
                            .foregroundStyle(.tertiary)
                    }
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .help("Show \(name)")
            } else {
                Label(name, systemImage: systemImage)
            }
        }
        .foregroundStyle(usesSecondaryStyle ? .secondary : .primary)
    }
}

import SwiftUI

/// Theme-aware live output and result summary for the latest matching command.
struct HomebrewCommandOutputView: View {
    @Environment(\.appAppearancePreference) private var appearancePreference
    let command: HomebrewCommand?
    @Bindable var library: PackageLibrary

    /// Dedicated console content for the current form command.
    var body: some View {
        Section("Output") {
            if let command,
               library.homebrewCommand == command,
               library.homebrewCommandStatus != .idle {
                HomebrewCommandStatusLabel(
                    operation: command.operation,
                    status: library.homebrewCommandStatus
                )

                if library.homebrewCommandOutput.isEmpty {
                    Text("Homebrew output will appear here while the command runs.")
                        .foregroundStyle(.secondary)
                } else {
                    ScrollView {
                        Text(library.homebrewCommandOutput.joined(separator: "\n"))
                            .font(.system(.callout, design: .monospaced))
                            .foregroundStyle(appearancePreference.palette.primaryLine)
                            .textSelection(.enabled)
                            .frame(maxWidth: .infinity, alignment: .topLeading)
                            .padding()
                    }
                    .defaultScrollAnchor(.bottom)
                    .frame(minHeight: 160, idealHeight: 220, maxHeight: 300)
                    .background(.regularMaterial)
                    .background(appearancePreference.palette.sidebar.opacity(0.72))
                    .clipShape(.rect(cornerRadius: 8))
                    .overlay {
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(appearancePreference.palette.highlight)
                    }
                }
            } else {
                Text("Run this command to see its live Homebrew output and result.")
                    .foregroundStyle(.secondary)
            }
        }
    }
}

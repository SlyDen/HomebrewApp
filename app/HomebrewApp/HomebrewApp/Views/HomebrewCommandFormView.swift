import SwiftData
import SwiftUI

/// Shared native form used by every allowed Homebrew command entry point.
struct HomebrewCommandFormView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.appAppearancePreference) private var appearancePreference
    @Bindable var model: HomebrewCommandFormModel
    @Bindable var library: PackageLibrary
    let introduction: LocalizedStringResource
    let isHomebrewProviderEnabled: Bool
    let showsCommandPicker: Bool
    let allowsPackageEditing: Bool
    @State private var commandTask: Task<Void, Never>?

    /// Validated fields, preview, controls, and streamed output.
    var body: some View {
        Form {
            HomebrewCommandIntroductionSection(introduction: introduction)

            if showsCommandPicker {
                HomebrewCommandSelectionSection(model: model)
            }

            if model.operation.requiresPackage {
                HomebrewCommandPackageSection(
                    model: model,
                    allowsPackageEditing: allowsPackageEditing
                )
            }

            if model.operation.allowsExtraArguments {
                HomebrewCommandOptionsSection(model: model)
            }

            HomebrewCommandPreviewSection(
                preview: model.commandPreview,
                validationMessage: model.validationMessage,
                availabilityMessage: availabilityMessage,
                isHomebrewProviderEnabled: isHomebrewProviderEnabled
            )

            HomebrewCommandControlsSection(
                operation: model.operation,
                canRun: canRun,
                isRunning: commandTask != nil,
                run: runCommand,
                cancel: cancelCommand
            )

            HomebrewCommandOutputView(
                command: try? model.command,
                library: library
            )
        }
        .formStyle(.grouped)
        .scrollContentBackground(.hidden)
        .background(appearancePreference.palette.editor)
        .tint(appearancePreference.palette.accent)
    }

    /// Whether the current package target appears in the installed snapshot.
    private var isInstalled: Bool {
        guard let command = try? model.command,
              let installedName = command.installedPackageName,
              let packageKind = command.packageKind else {
            return false
        }
        return library.isPackageInstalled(named: installedName, kind: packageKind)
    }

    /// Package-state guidance appropriate to the selected operation.
    private var availabilityMessage: LocalizedStringResource? {
        if model.operation.rejectsInstalledPackage, isInstalled {
            return "This package is already installed."
        }
        if model.operation.requiresInstalledPackage, isInstalled == false,
           model.validationMessage == nil {
            return "This package is not in the installed package list."
        }
        return nil
    }

    /// Whether every prerequisite for executing the current command is met.
    private var canRun: Bool {
        guard (try? model.command) != nil,
              isHomebrewProviderEnabled,
              library.isLoading == false,
              commandTask == nil else {
            return false
        }
        if model.operation.rejectsInstalledPackage {
            return isInstalled == false
        }
        if model.operation.requiresInstalledPackage {
            return isInstalled
        }
        return true
    }

    /// Starts the shared package-library command path.
    private func runCommand() {
        guard let command = try? model.command, canRun else { return }

        commandTask = Task {
            await library.runHomebrewCommand(command, context: modelContext)
            commandTask = nil
        }
    }

    /// Cooperatively cancels the active Homebrew process.
    private func cancelCommand() {
        commandTask?.cancel()
    }
}

/// Introductory guidance above command fields.
private struct HomebrewCommandIntroductionSection: View {
    let introduction: LocalizedStringResource

    var body: some View {
        Section {
            Text(introduction)
                .foregroundStyle(.secondary)
        }
    }
}

/// Native allow-list picker for the command runner.
private struct HomebrewCommandSelectionSection: View {
    @Bindable var model: HomebrewCommandFormModel

    var body: some View {
        Section("Command") {
            Picker("Homebrew command", selection: $model.operation) {
                ForEach(HomebrewCommandOperation.allCases) { operation in
                    Label(operation.title, systemImage: operation.systemImage)
                        .tag(operation)
                }
            }
            .pickerStyle(.menu)

            Text("Only the commands in this menu are supported. Scripts and arbitrary commands are never executed.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}

/// Typed package target fields for package-scoped commands.
private struct HomebrewCommandPackageSection: View {
    @Bindable var model: HomebrewCommandFormModel
    let allowsPackageEditing: Bool

    var body: some View {
        Section("Package") {
            if allowsPackageEditing {
                TextField(
                    "Package identity",
                    text: $model.packageName,
                    prompt: Text("wget or user/tap/package")
                )
                .textContentType(.none)
            } else {
                LabeledContent("Package", value: model.packageName)
            }

            Picker("Package type", selection: $model.kind) {
                ForEach(ManagedPackageKind.allCases) { kind in
                    Label(kind.title, systemImage: kind.systemImage)
                        .tag(kind)
                }
            }
            .pickerStyle(.segmented)
            .disabled(allowsPackageEditing == false)
        }
    }
}

/// Validated extra options for commands that accept Homebrew flags.
private struct HomebrewCommandOptionsSection: View {
    @Bindable var model: HomebrewCommandFormModel

    var body: some View {
        Section {
            TextField(
                "Extra parameters",
                text: $model.extraParameters,
                prompt: Text("--force --verbose")
            )
            Text(
                """
                Options are parsed into separate arguments. Use --option=value for values; \
                shell operators and additional package targets are rejected.
                """
            )
            .font(.caption)
            .foregroundStyle(.secondary)
        } header: {
            Text(model.operation.optionsTitle)
        }
    }
}

/// Theme-aware argv preview and validation guidance.
private struct HomebrewCommandPreviewSection: View {
    @Environment(\.appAppearancePreference) private var appearancePreference
    let preview: String
    let validationMessage: String?
    let availabilityMessage: LocalizedStringResource?
    let isHomebrewProviderEnabled: Bool

    var body: some View {
        Section("Command Preview") {
            Text(preview)
                .font(.system(.body, design: .monospaced))
                .foregroundStyle(appearancePreference.palette.primaryLine)
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
                .background(.regularMaterial)
                .background(appearancePreference.palette.sidebar.opacity(0.72))
                .clipShape(.rect(cornerRadius: 8))
                .overlay {
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(appearancePreference.palette.highlight)
                }

            if let validationMessage {
                Label(validationMessage, systemImage: "exclamationmark.triangle")
                    .foregroundStyle(.red)
            } else if isHomebrewProviderEnabled == false {
                Label(
                    "Enable the Homebrew provider in Settings before running this command.",
                    systemImage: "exclamationmark.triangle"
                )
                .foregroundStyle(.orange)
            } else if let availabilityMessage {
                Label(availabilityMessage, systemImage: "info.circle")
                    .foregroundStyle(appearancePreference.palette.secondaryLine)
            }
        }
    }
}

/// Run and cancellation controls for the selected operation.
private struct HomebrewCommandControlsSection: View {
    let operation: HomebrewCommandOperation
    let canRun: Bool
    let isRunning: Bool
    let run: () -> Void
    let cancel: () -> Void

    var body: some View {
        Section {
            HStack {
                Button(role: operation == .uninstall ? .destructive : nil, action: run) {
                    Label(operation.runTitle, systemImage: operation.systemImage)
                }
                .buttonStyle(.borderedProminent)
                .disabled(canRun == false)

                if isRunning {
                    Button("Cancel", systemImage: "stop.fill", role: .cancel, action: cancel)
                }
            }
        }
    }
}

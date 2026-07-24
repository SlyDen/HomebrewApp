import Foundation
import Observation

/// Editable state and validation for the constrained Homebrew command form.
@MainActor
@Observable
final class HomebrewCommandFormModel {
    /// Explicit command selected from the app's allow-list.
    var operation: HomebrewCommandOperation {
        didSet {
            if operation.allowsExtraArguments == false {
                extraParameters = ""
            }
        }
    }

    /// Short or fully qualified package identity.
    var packageName: String

    /// Explicit package category used to add `--formula` or `--cask`.
    var kind: ManagedPackageKind

    /// User-facing whitespace-separated Homebrew command options.
    var extraParameters: String

    /// Creates a blank or package-focused command form.
    init(
        operation: HomebrewCommandOperation = .install,
        packageName: String = "",
        kind: ManagedPackageKind = .formula,
        extraParameters: String = ""
    ) {
        self.operation = operation
        self.packageName = packageName
        self.kind = kind
        self.extraParameters = operation.allowsExtraArguments ? extraParameters : ""
    }

    /// Validated command represented by the current fields.
    var command: HomebrewCommand {
        get throws {
            try HomebrewCommand(
                operation: operation,
                packageName: operation.requiresPackage ? packageName : nil,
                packageKind: operation.requiresPackage ? kind : nil,
                extraParameters: extraParameters
            )
        }
    }

    /// Preview text or a neutral placeholder while required input is missing.
    var commandPreview: String {
        guard let command = try? command else {
            return operation.requiresPackage
                && packageName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                ? "brew \(operation.rawValue) …"
                : "Command preview unavailable"
        }
        return command.displayString
    }

    /// Localized validation guidance for the current fields.
    var validationMessage: String? {
        do {
            _ = try command
            return nil
        } catch {
            return error.localizedDescription
        }
    }
}

import Foundation

/// Homebrew operations deliberately exposed by the native command runner.
nonisolated enum HomebrewCommandOperation: String, CaseIterable, Identifiable, Sendable {
    case install
    case info
    case missing
    case doctor
    case vulns
    case update
    case upgrade
    case cleanup
    case uninstall

    var id: String { rawValue }

    /// Understandable command name shown in the picker.
    var title: LocalizedStringResource {
        switch self {
        case .install: "Install Package"
        case .info: "Package Info"
        case .missing: "Missing Dependencies"
        case .doctor: "Homebrew Doctor"
        case .vulns: "Security Vulnerabilities"
        case .update: "Update Homebrew"
        case .upgrade: "Upgrade Package"
        case .cleanup: "Cleanup"
        case .uninstall: "Uninstall Package"
        }
    }

    /// Button title for executing this operation.
    var runTitle: LocalizedStringResource {
        switch self {
        case .install: "Run Install"
        case .info: "Show Package Info"
        case .missing: "Check Missing Dependencies"
        case .doctor: "Run Homebrew Doctor"
        case .vulns: "Check Vulnerabilities"
        case .update: "Update Homebrew"
        case .upgrade: "Run Upgrade"
        case .cleanup: "Run Cleanup"
        case .uninstall: "Run Uninstall"
        }
    }

    /// Section title for the operation-specific Homebrew flags field.
    var optionsTitle: LocalizedStringResource {
        switch self {
        case .install: "Install Options"
        case .info: "Info Options"
        case .upgrade: "Upgrade Options"
        case .uninstall: "Uninstall Options"
        case .missing, .doctor, .vulns, .update, .cleanup: "Command Options"
        }
    }

    /// SF Symbol used by command selection and execution controls.
    var systemImage: String {
        switch self {
        case .install: "square.and.arrow.down"
        case .info: "info.circle"
        case .missing: "exclamationmark.triangle"
        case .doctor: "stethoscope"
        case .vulns: "shield"
        case .update: "arrow.trianglehead.2.clockwise.rotate.90"
        case .upgrade: "arrow.up.circle"
        case .cleanup: "sparkles"
        case .uninstall: "trash"
        }
    }

    /// Whether this command requires exactly one typed package target.
    var requiresPackage: Bool {
        switch self {
        case .install, .info, .upgrade, .uninstall: true
        case .missing, .doctor, .vulns, .update, .cleanup: false
        }
    }

    /// Whether this command accepts additional validated Homebrew options.
    var allowsExtraArguments: Bool {
        switch self {
        case .install, .info, .upgrade, .uninstall: true
        case .missing, .doctor, .vulns, .update, .cleanup: false
        }
    }

    /// Whether execution is meaningful only for an installed package.
    var requiresInstalledPackage: Bool {
        switch self {
        case .upgrade, .uninstall: true
        case .install, .info, .missing, .doctor, .vulns, .update, .cleanup: false
        }
    }

    /// Whether execution should be prevented for an already installed package.
    var rejectsInstalledPackage: Bool {
        self == .install
    }

    /// Whether the installed package snapshot should refresh after success.
    var refreshesInstalledPackages: Bool {
        switch self {
        case .install, .upgrade, .cleanup, .uninstall: true
        case .info, .missing, .doctor, .vulns, .update: false
        }
    }

    /// Whether the existing administrator-authentication bridge may be used.
    var allowsAdministratorAuthentication: Bool {
        switch self {
        case .install, .upgrade, .uninstall: true
        case .info, .missing, .doctor, .vulns, .update, .cleanup: false
        }
    }

    /// Runtime limit appropriate to the selected operation.
    var timeout: TimeInterval {
        switch self {
        case .install, .upgrade:
            60 * 60
        case .update:
            30 * 60
        case .cleanup:
            15 * 60
        case .doctor, .vulns:
            15 * 60
        case .info, .missing, .uninstall:
            10 * 60
        }
    }

    /// Short progress text shown before Homebrew emits its first line.
    var progressTitle: LocalizedStringResource {
        switch self {
        case .install: "Installing package"
        case .info: "Loading package information"
        case .missing: "Checking for missing dependencies"
        case .doctor: "Checking the Homebrew environment"
        case .vulns: "Checking for security vulnerabilities"
        case .update: "Updating Homebrew"
        case .upgrade: "Upgrading package"
        case .cleanup: "Cleaning up Homebrew"
        case .uninstall: "Uninstalling package"
        }
    }

    /// Success status shown after the command exits cleanly.
    var completionTitle: LocalizedStringResource {
        switch self {
        case .install: "Install completed"
        case .info: "Package information loaded"
        case .missing: "Missing dependency check completed"
        case .doctor: "Homebrew Doctor completed"
        case .vulns: "Vulnerability check completed"
        case .update: "Homebrew update completed"
        case .upgrade: "Upgrade completed"
        case .cleanup: "Cleanup completed"
        case .uninstall: "Uninstall completed"
        }
    }
}

/// A validated Homebrew argument vector selected from the app's command allow-list.
nonisolated struct HomebrewCommand: Equatable, Sendable {
    let operation: HomebrewCommandOperation
    let packageName: String?
    let packageKind: ManagedPackageKind?
    let extraArguments: [String]

    /// Creates a safe command from already tokenized options.
    init(
        operation: HomebrewCommandOperation,
        packageName: String? = nil,
        packageKind: ManagedPackageKind? = nil,
        extraArguments: [String] = []
    ) throws {
        let normalizedPackageName = packageName?
            .trimmingCharacters(in: .whitespacesAndNewlines)

        if operation.requiresPackage {
            guard let normalizedPackageName, let packageKind else {
                throw HomebrewInstallValidationError.packageNameRequired
            }
            try HomebrewInstallArgumentValidator.validatePackageName(normalizedPackageName)
            self.packageName = normalizedPackageName
            self.packageKind = packageKind
        } else {
            guard normalizedPackageName?.isEmpty != false, packageKind == nil else {
                throw HomebrewInstallValidationError.packageNotSupported
            }
            self.packageName = nil
            self.packageKind = nil
        }

        guard operation.allowsExtraArguments || extraArguments.isEmpty else {
            throw HomebrewInstallValidationError.optionsNotSupported
        }
        try HomebrewInstallArgumentValidator.validate(extraArguments: extraArguments)

        self.operation = operation
        self.extraArguments = extraArguments
    }

    /// Creates a safe command from the user-facing parameters field.
    init(
        operation: HomebrewCommandOperation,
        packageName: String? = nil,
        packageKind: ManagedPackageKind? = nil,
        extraParameters: String
    ) throws {
        let extraArguments = try HomebrewInstallArgumentParser.arguments(from: extraParameters)
        try self.init(
            operation: operation,
            packageName: packageName,
            packageKind: packageKind,
            extraArguments: extraArguments
        )
    }

    /// Arguments passed directly to Homebrew after the `brew` executable.
    var arguments: [String] {
        guard let packageName, let packageKind else {
            return [operation.rawValue]
        }

        let packageFlag = switch packageKind {
        case .formula: "--formula"
        case .cask: "--cask"
        }
        return [operation.rawValue, packageFlag] + extraArguments + [packageName]
    }

    /// Human-readable command preview without changing any argv values.
    var displayString: String {
        "brew \(arguments.map(\.displayArgument).joined(separator: " "))"
    }

    /// Final component used to compare a qualified target with installed snapshots.
    var installedPackageName: String? {
        packageName?.split(separator: "/").last.map(String.init)
    }
}

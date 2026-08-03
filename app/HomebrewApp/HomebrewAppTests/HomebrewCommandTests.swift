import Testing
@testable import HomebrewApp

struct HomebrewCommandTests {
    struct CommandCase: Sendable {
        let operation: HomebrewCommandOperation
        let packageName: String?
        let packageKind: ManagedPackageKind?
        let extraParameters: String
        let expectedArguments: [String]
    }

    @Test(
        "Builds the allowed Homebrew argument vectors",
        arguments: [
            CommandCase(
                operation: .install,
                packageName: "user/tap/tool",
                packageKind: .formula,
                extraParameters: "--HEAD",
                expectedArguments: ["install", "--formula", "--HEAD", "user/tap/tool"]
            ),
            CommandCase(
                operation: .info,
                packageName: "visual-studio-code",
                packageKind: .cask,
                extraParameters: "--verbose",
                expectedArguments: ["info", "--cask", "--verbose", "visual-studio-code"]
            ),
            CommandCase(
                operation: .update,
                packageName: nil,
                packageKind: nil,
                extraParameters: "",
                expectedArguments: ["update"]
            ),
            CommandCase(
                operation: .missing,
                packageName: nil,
                packageKind: nil,
                extraParameters: "",
                expectedArguments: ["missing"]
            ),
            CommandCase(
                operation: .doctor,
                packageName: nil,
                packageKind: nil,
                extraParameters: "",
                expectedArguments: ["doctor"]
            ),
            CommandCase(
                operation: .vulns,
                packageName: nil,
                packageKind: nil,
                extraParameters: "",
                expectedArguments: ["vulns"]
            ),
            CommandCase(
                operation: .upgrade,
                packageName: "wget",
                packageKind: .formula,
                extraParameters: "--dry-run",
                expectedArguments: ["upgrade", "--formula", "--dry-run", "wget"]
            ),
            CommandCase(
                operation: .cleanup,
                packageName: nil,
                packageKind: nil,
                extraParameters: "",
                expectedArguments: ["cleanup"]
            ),
            CommandCase(
                operation: .uninstall,
                packageName: "user/tap/app",
                packageKind: .cask,
                extraParameters: "--force",
                expectedArguments: ["uninstall", "--cask", "--force", "user/tap/app"]
            )
        ]
    )
    func buildsAllowedArgumentVectors(_ commandCase: CommandCase) throws {
        let command = try HomebrewCommand(
            operation: commandCase.operation,
            packageName: commandCase.packageName,
            packageKind: commandCase.packageKind,
            extraParameters: commandCase.extraParameters
        )

        #expect(command.arguments == commandCase.expectedArguments)
        #expect(command.displayString == "brew \(commandCase.expectedArguments.joined(separator: " "))")
    }

    @Test(
        "Package commands require a typed target",
        arguments: [
            HomebrewCommandOperation.install,
            .info,
            .upgrade,
            .uninstall
        ]
    )
    func packageCommandsRequireTarget(_ operation: HomebrewCommandOperation) {
        #expect(throws: HomebrewInstallValidationError.packageNameRequired) {
            try HomebrewCommand(operation: operation)
        }
    }

    @Test(
        "Targetless commands reject package fields",
        arguments: [
            HomebrewCommandOperation.missing,
            .doctor,
            .vulns,
            .update,
            .cleanup
        ]
    )
    func targetlessCommandsRejectPackageFields(_ operation: HomebrewCommandOperation) {
        #expect(throws: HomebrewInstallValidationError.packageNotSupported) {
            try HomebrewCommand(
                operation: operation,
                packageName: "wget",
                packageKind: .formula
            )
        }
    }

    @Test(
        "Targetless commands reject extra parameters",
        arguments: [
            HomebrewCommandOperation.missing,
            .doctor,
            .vulns,
            .update,
            .cleanup
        ]
    )
    func targetlessCommandsRejectExtraParameters(_ operation: HomebrewCommandOperation) {
        #expect(throws: HomebrewInstallValidationError.optionsNotSupported) {
            try HomebrewCommand(
                operation: operation,
                extraParameters: "--verbose"
            )
        }
    }

    @Test @MainActor func selectionClearsFieldsThatAreNotSupported() throws {
        let model = HomebrewCommandFormModel(
            operation: .install,
            packageName: "wget",
            kind: .formula,
            extraParameters: "--HEAD"
        )

        model.operation = .update
        let updateCommand = try model.command

        #expect(model.extraParameters.isEmpty)
        #expect(model.operation.requiresPackage == false)
        #expect(updateCommand.arguments == ["update"])

        model.operation = .uninstall
        let uninstallCommand = try model.command

        #expect(model.operation.requiresPackage)
        #expect(uninstallCommand.arguments == ["uninstall", "--formula", "wget"])
    }

    @Test func allExposedCommandsBelongToTheAllowList() {
        #expect(
            HomebrewCommandOperation.allCases.map(\.rawValue)
                == [
                    "install", "info", "missing", "doctor", "vulns",
                    "update", "upgrade", "cleanup", "uninstall"
                ]
        )
    }
}

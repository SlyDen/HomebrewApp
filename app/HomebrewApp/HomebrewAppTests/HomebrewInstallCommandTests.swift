import Testing
@testable import HomebrewApp

struct HomebrewInstallCommandTests {
    @Test func buildsTypeQualifiedInstallArguments() throws {
        let formula = try HomebrewInstallCommand(packageName: "wget", kind: .formula)
        let cask = try HomebrewInstallCommand(
            packageName: "darrylmorley/whatcable/whatcable",
            kind: .cask,
            extraArguments: ["--force", "--language=en-US"]
        )

        #expect(formula.arguments == ["install", "--formula", "wget"])
        #expect(
            cask.arguments == [
                "install",
                "--cask",
                "--force",
                "--language=en-US",
                "darrylmorley/whatcable/whatcable"
            ]
        )
        #expect(
            cask.displayString
                == "brew install --cask --force --language=en-US darrylmorley/whatcable/whatcable"
        )
    }

    @Test func tokenizesQuotedOptionValuesWithoutShellEvaluation() throws {
        let command = try HomebrewInstallCommand(
            packageName: "visual-studio-code",
            kind: .cask,
            extraParameters: #"--force --appdir="/Applications/Developer Tools""#
        )

        #expect(command.extraArguments == ["--force", "--appdir=/Applications/Developer Tools"])
        #expect(
            command.displayString
                == #"brew install --cask --force "--appdir=/Applications/Developer Tools" visual-studio-code"#
        )
    }

    @Test(
        "Rejects unsafe or positional install parameters",
        arguments: [
            "--force; whoami",
            "--force | tee /tmp/output",
            "--force another-package",
            "-",
            "--",
            "--cask",
            "--formula=wget",
            #"--appdir="$(whoami)""#
        ]
    )
    func rejectsUnsafeOrPositionalParameters(_ parameters: String) {
        #expect(throws: (any Error).self) {
            try HomebrewInstallCommand(
                packageName: "wget",
                kind: .formula,
                extraParameters: parameters
            )
        }
    }

    @Test(
        "Rejects invalid package identities",
        arguments: ["", "--debug", "user/tap", "user//package", "wget;whoami", "/tmp/formula.rb"]
    )
    func rejectsInvalidPackageIdentities(_ packageName: String) {
        #expect(throws: (any Error).self) {
            try HomebrewInstallCommand(packageName: packageName, kind: .formula)
        }
    }

    @Test func reportsMalformedQuotedParameters() {
        #expect(throws: HomebrewInstallValidationError.unterminatedQuote) {
            try HomebrewInstallArgumentParser.arguments(from: #"--appdir="/Applications/Tools"#)
        }
    }
}

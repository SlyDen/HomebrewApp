import Foundation

/// A validated, type-qualified Homebrew installation command shared by UI,
/// logging, and execution.
nonisolated struct HomebrewInstallCommand: Equatable, Sendable {
    /// Short or tap-qualified package name passed to Homebrew.
    let packageName: String

    /// Package category that determines the Homebrew install flag.
    let kind: ManagedPackageKind

    /// Additional `brew install` option arguments.
    let extraArguments: [String]

    /// Creates a command after validating its package identity and option arguments.
    ///
    /// Extra arguments must be options. Positional values use `--option=value`
    /// syntax so a second package target cannot be smuggled into the request.
    init(
        packageName: String,
        kind: ManagedPackageKind,
        extraArguments: [String] = []
    ) throws {
        let normalizedPackageName = packageName.trimmingCharacters(in: .whitespacesAndNewlines)
        try HomebrewInstallArgumentValidator.validatePackageName(normalizedPackageName)
        try HomebrewInstallArgumentValidator.validate(extraArguments: extraArguments)

        self.packageName = normalizedPackageName
        self.kind = kind
        self.extraArguments = extraArguments
    }

    /// Creates a command from the user-facing extra-parameters field.
    init(
        packageName: String,
        kind: ManagedPackageKind,
        extraParameters: String
    ) throws {
        try self.init(
            packageName: packageName,
            kind: kind,
            extraArguments: HomebrewInstallArgumentParser.arguments(from: extraParameters)
        )
    }

    /// Arguments passed to the Homebrew executable after `brew`.
    var arguments: [String] {
        let packageFlag = switch kind {
        case .formula: "--formula"
        case .cask: "--cask"
        }
        return ["install", packageFlag] + extraArguments + [packageName]
    }

    /// Human-readable command text shown in previews and the operation log.
    var displayString: String {
        "brew \(arguments.map(\.displayArgument).joined(separator: " "))"
    }

    /// General command representation used by the shared service path.
    var homebrewCommand: HomebrewCommand {
        get throws {
            try HomebrewCommand(
                operation: .install,
                packageName: packageName,
                packageKind: kind,
                extraArguments: extraArguments
            )
        }
    }
}

/// Validation failures for constrained Homebrew command input.
nonisolated enum HomebrewInstallValidationError: LocalizedError, Equatable, Sendable {
    case packageNameRequired
    case invalidPackageName
    case tooManyArguments
    case parametersTooLong
    case unterminatedQuote
    case danglingEscape
    case packageNotSupported
    case optionsNotSupported
    case optionRequired(String)
    case reservedOption(String)
    case unsafeSyntax(String)

    /// User-facing correction guidance.
    var errorDescription: String? {
        switch self {
        case .packageNameRequired:
            "Enter a formula or cask name."
        case .invalidPackageName:
            "Use a package name or a fully qualified user/tap/package identity."
        case .tooManyArguments:
            "Enter no more than 64 command options."
        case .parametersTooLong:
            "Command parameters must be 4,096 characters or fewer."
        case .unterminatedQuote:
            "Close the quoted command option."
        case .danglingEscape:
            "A command option cannot end with an escape character."
        case .packageNotSupported:
            "The selected command does not accept a package target."
        case .optionsNotSupported:
            "The selected command does not accept extra parameters."
        case .optionRequired(let argument):
            "“\(argument)” is not an option. Use --option=value when an option needs a value."
        case .reservedOption(let argument):
            "Choose Formula or Cask with the package type control instead of \(argument)."
        case .unsafeSyntax(let argument):
            "“\(argument)” contains shell syntax that is not allowed."
        }
    }
}

/// Tokenizes an options field without evaluating it as a shell command.
nonisolated enum HomebrewInstallArgumentParser {
    /// Converts a quoted, whitespace-separated options field into argv elements.
    static func arguments(from input: String) throws -> [String] {
        guard input.count <= 4_096 else {
            throw HomebrewInstallValidationError.parametersTooLong
        }

        var tokenizer = HomebrewInstallArgumentTokenizer()
        let arguments = try tokenizer.tokenize(input)
        try HomebrewInstallArgumentValidator.validate(extraArguments: arguments)
        return arguments
    }
}

/// Stateful quote parser that never evaluates expansion or command syntax.
nonisolated private struct HomebrewInstallArgumentTokenizer {
    private enum Quote {
        case single
        case double
    }

    private var arguments: [String] = []
    private var current = ""
    private var quote: Quote?
    private var isEscaping = false
    private var hasContent = false

    mutating func tokenize(_ input: String) throws -> [String] {
        for character in input {
            consume(character)
        }
        guard isEscaping == false else {
            throw HomebrewInstallValidationError.danglingEscape
        }
        guard quote == nil else {
            throw HomebrewInstallValidationError.unterminatedQuote
        }
        finishArgument()
        return arguments
    }

    private mutating func consume(_ character: Character) {
        if isEscaping {
            append(character)
            isEscaping = false
            return
        }

        switch quote {
        case .single:
            consumeSingleQuoted(character)
        case .double:
            consumeDoubleQuoted(character)
        case nil:
            consumeUnquoted(character)
        }
    }

    private mutating func consumeSingleQuoted(_ character: Character) {
        if character == "'" {
            quote = nil
        } else {
            append(character)
        }
    }

    private mutating func consumeDoubleQuoted(_ character: Character) {
        if character == "\"" {
            quote = nil
        } else if character == "\\" {
            isEscaping = true
        } else {
            append(character)
        }
    }

    private mutating func consumeUnquoted(_ character: Character) {
        if character.isWhitespace {
            finishArgument()
        } else if character == "'" {
            quote = .single
            hasContent = true
        } else if character == "\"" {
            quote = .double
            hasContent = true
        } else if character == "\\" {
            isEscaping = true
            hasContent = true
        } else {
            append(character)
        }
    }

    private mutating func append(_ character: Character) {
        current.append(character)
        hasContent = true
    }

    private mutating func finishArgument() {
        guard hasContent else { return }
        arguments.append(current)
        current = ""
        hasContent = false
    }
}

/// Applies the allow-list shared by parsed UI input and service-bound commands.
nonisolated enum HomebrewInstallArgumentValidator {
    private static let allowedPackageCharacters = CharacterSet(
        charactersIn: "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789@+._-/"
    )
    private static let forbiddenOptionCharacters = CharacterSet(charactersIn: ";|&<>`$\n\r\u{0}")

    static func validatePackageName(_ packageName: String) throws {
        guard packageName.isEmpty == false else {
            throw HomebrewInstallValidationError.packageNameRequired
        }

        let segments = packageName.split(separator: "/", omittingEmptySubsequences: false)
        let hasSupportedShape = segments.count == 1 || segments.count == 3
        let hasValidSegments = segments.allSatisfy { segment in
            segment.isEmpty == false && segment != "." && segment != ".."
        }
        let usesAllowedCharacters = packageName.unicodeScalars.allSatisfy {
            allowedPackageCharacters.contains($0)
        }

        guard packageName.count <= 255,
              packageName.hasPrefix("-") == false,
              hasSupportedShape,
              hasValidSegments,
              usesAllowedCharacters else {
            throw HomebrewInstallValidationError.invalidPackageName
        }
    }

    static func validate(extraArguments: [String]) throws {
        guard extraArguments.count <= 64 else {
            throw HomebrewInstallValidationError.tooManyArguments
        }

        for argument in extraArguments {
            guard argument.hasPrefix("-"), argument != "-", argument != "--" else {
                throw HomebrewInstallValidationError.optionRequired(argument)
            }
            if argument == "--formula"
                || argument.hasPrefix("--formula=")
                || argument == "--cask"
                || argument.hasPrefix("--cask=") {
                throw HomebrewInstallValidationError.reservedOption(argument)
            }
            if argument.unicodeScalars.contains(where: forbiddenOptionCharacters.contains)
                || argument.unicodeScalars.contains(where: { $0.value < 0x20 || $0.value == 0x7F }) {
                throw HomebrewInstallValidationError.unsafeSyntax(argument)
            }
        }
    }
}

nonisolated extension String {
    /// Quotes whitespace in a preview without changing the argv value used at execution.
    var displayArgument: String {
        guard contains(where: \.isWhitespace) else { return self }
        return "\"\(replacing("\\", with: "\\\\").replacing("\"", with: "\\\""))\""
    }
}

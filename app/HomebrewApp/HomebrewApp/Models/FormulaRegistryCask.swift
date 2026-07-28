import Foundation

/// Stable subset of the public Homebrew cask schema used by Discover.
nonisolated struct FormulaRegistryCask: Decodable, Equatable, Sendable {
    /// Short cask token accepted by `brew install --cask`.
    let token: String

    /// Tap-qualified token when supplied by Homebrew.
    let fullToken: String

    /// Tap that publishes the cask.
    let tap: String

    /// Previous tokens retained as searchable aliases.
    let oldTokens: [String]

    /// Short description supplied by the cask author.
    let summary: String?

    /// Upstream project homepage.
    let homepage: URL?

    /// Version currently published by the registry.
    let version: String?

    /// Whether maintainers have deprecated the cask.
    let isDeprecated: Bool

    /// Whether maintainers have disabled new installations.
    let isDisabled: Bool

    /// Shared catalog representation used by the Discover UI and install workflow.
    var catalogItem: FormulaRegistryFormula {
        FormulaRegistryFormula(
            name: token,
            kind: .cask,
            fullName: fullToken,
            tap: tap,
            aliases: oldTokens,
            summary: summary,
            homepage: homepage,
            versions: FormulaRegistryVersions(stable: version, head: nil, hasBottle: false),
            isDeprecated: isDeprecated,
            isDisabled: isDisabled
        )
    }

    private enum CodingKeys: String, CodingKey {
        case token
        case fullToken = "full_token"
        case tap
        case oldTokens = "old_tokens"
        case summary = "desc"
        case homepage
        case version
        case isDeprecated = "deprecated"
        case isDisabled = "disabled"
    }

    /// Decodes the additive Homebrew cask schema while tolerating optional metadata.
    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        token = try container.decode(String.self, forKey: .token)
        fullToken = try container.decodeIfPresent(String.self, forKey: .fullToken) ?? token
        tap = try container.decodeIfPresent(String.self, forKey: .tap) ?? "homebrew/cask"
        oldTokens = try container.decodeIfPresent([String].self, forKey: .oldTokens) ?? []
        summary = try container.decodeIfPresent(String.self, forKey: .summary)
        version = try container.decodeIfPresent(String.self, forKey: .version)
        isDeprecated = try container.decodeIfPresent(Bool.self, forKey: .isDeprecated) ?? false
        isDisabled = try container.decodeIfPresent(Bool.self, forKey: .isDisabled) ?? false

        if let homepageString = try container.decodeIfPresent(String.self, forKey: .homepage),
           let homepage = URL(string: homepageString),
           homepage.scheme != nil {
            self.homepage = homepage
        } else {
            homepage = nil
        }
    }
}

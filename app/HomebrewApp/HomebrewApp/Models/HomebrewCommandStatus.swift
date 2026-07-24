import Foundation

/// Result state for the latest allowed Homebrew command.
enum HomebrewCommandStatus: Equatable, Sendable {
    /// No custom command has run in this app session.
    case idle

    /// Homebrew is currently processing the command.
    case running

    /// Homebrew completed the command successfully.
    case succeeded

    /// The command task was cancelled.
    case cancelled

    /// Homebrew rejected or failed the command.
    case failed(String)
}

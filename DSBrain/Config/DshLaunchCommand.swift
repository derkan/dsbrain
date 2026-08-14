import Foundation

/// Shell details for the DSH coding-agent web server (`npx @deepseek-ai/dsh web`).
enum DshLaunchCommand {
    /// Shell used to run the configured command (`bash -lc`).
    static let shellPath = "/bin/bash"

    /// Default launch command. `npx` resolves and runs the DSH web server, which
    /// prints its `dsh web:` URL to stdout.
    static let defaultCommand = "npx @deepseek-ai/dsh web"

    /// Flatten newlines / optional `\` continuations into one shell line for `bash -lc`.
    static func normalizedForShell(_ command: String) -> String {
        LaunchCommand.normalizedForShell(command)
    }

    /// Preview string for Preferences.
    static func preview(command: String) -> String {
        LaunchCommand.preview(command: command)
    }
}
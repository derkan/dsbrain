import Foundation

/// Shell details for the DSH coding-agent web server (`npx @deepseek-ai/dsh web`).
enum DshLaunchCommand {
    /// Shell used to run the configured command (`bash -lc`).
    static let shellPath = "/bin/bash"

    /// Default launch command. `npx` resolves and runs the DSH web server, which
    /// prints its `dsh web:` URL to stdout.
    static let defaultCommand = "npx @deepseek-ai/dsh web"

    static let defaultHost = "127.0.0.1"
    static let defaultPort = 3080

    /// Flatten newlines / optional `\` continuations into one shell line for `bash -lc`.
    static func normalizedForShell(_ command: String) -> String {
        LaunchCommand.normalizedForShell(command)
    }

    /// Preview string for Preferences.
    static func preview(command: String) -> String {
        LaunchCommand.preview(command: command)
    }

    /// `--host` in the DSH launch command (wildcard binds become loopback for the client URL).
    static func host(from command: String) -> String {
        let raw = LaunchCommand.flagValue("host", in: command) ?? defaultHost
        if raw == "0.0.0.0" || raw == "::" || raw == "[::]" { return defaultHost }
        return raw
    }

    /// `--port` in the DSH launch command (default 3080, not ds4-server's 8080).
    static func port(from command: String) -> Int {
        guard let raw = LaunchCommand.flagValue("port", in: command),
              let value = Int(raw), value > 0, value <= 65535
        else { return defaultPort }
        return value
    }

    /// UI URL from the launch command, or `http://127.0.0.1:3080/`.
    static func webURL(fromCommand command: String) -> URL {
        makeURL(host: host(from: command), port: port(from: command))
    }

    /// `dsh web: http://127.0.0.1:3080/` (optional ` (LAN: …)` suffix).
    static func advertisedWebURL(fromLogLine line: String) -> URL? {
        guard let marker = line.range(of: "dsh web:", options: .caseInsensitive) else { return nil }
        let rest = line[marker.upperBound...].trimmingCharacters(in: .whitespaces)
        guard let token = rest.split(whereSeparator: { $0.isWhitespace }).first else { return nil }
        return URL(string: String(token))
    }

    static func makeURL(host: String, port: Int) -> URL {
        var components = URLComponents()
        components.scheme = "http"
        if host.contains(":") && !host.hasPrefix("[") {
            components.host = host
        } else {
            components.host = host
        }
        components.port = port
        components.path = "/"
        return components.url ?? URL(string: "http://\(defaultHost):\(defaultPort)/")!
    }
}
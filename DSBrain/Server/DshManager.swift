import Foundation
import Combine

/// Manages the DSH coding-agent web server (`npx @deepseek-ai/dsh web`) as a
/// second background process, separate from ds4-server. Captures its stdout/
/// stderr into a popover ring buffer.
final class DshManager: ObservableObject {
    static let shared = DshManager()

    @Published private(set) var isRunning = false
    @Published private(set) var recentLogs: [String] = []
    @Published private(set) var errorMessage: String?
    /// Bind URL printed as `dsh web: http://…` (overrides command host/port when present).
    @Published private(set) var advertisedWebURL: URL?

    private var process: Process?
    private var stdoutPipe: Pipe?
    private var stderrPipe: Pipe?
    private var maxLogLines = 200
    private var intentionalStop = false

    private init() {}

    /// Resolved DSH web UI URL: advertised log line, else launch-command host/port, else default.
    func webURL(config: AppConfig? = nil) -> URL {
        if let advertisedWebURL { return advertisedWebURL }
        let command = (config ?? ConfigManager.shared.load()).dsh.launchCommand
        return DshLaunchCommand.webURL(fromCommand: command)
    }

    func start(config: AppConfig) {
        start(command: config.dsh.launchCommand, maxLogLines: config.dsh.maxLogLines)
    }

    /// Start DSH with an explicit command (used by the Preferences Start button).
    func start(command: String, maxLogLines: Int = 200) {
        guard !isRunning else { return }
        self.maxLogLines = max(10, maxLogLines)
        intentionalStop = false
        errorMessage = nil
        advertisedWebURL = nil
        recentLogs.removeAll()

        let normalized = command.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !normalized.isEmpty else {
            errorMessage = "DSH launch command is empty. Set it in Preferences."
            return
        }

        let stdout = Pipe()
        let stderr = Pipe()
        stdoutPipe = stdout
        stderrPipe = stderr

        let process = Process()
        process.executableURL = URL(fileURLWithPath: DshLaunchCommand.shellPath)
        process.arguments = ["-lc", DshLaunchCommand.normalizedForShell(normalized)]
        // Run npx from the user's home so it resolves cleanly; an explicit `cd`
        // in the command overrides this.
        process.currentDirectoryURL = FileManager.default.homeDirectoryForCurrentUser
        process.standardOutput = stdout
        process.standardError = stderr
        process.standardInput = FileHandle.nullDevice
        process.environment = ProcessInfo.processInfo.environment

        process.terminationHandler = { [weak self] proc in
            DispatchQueue.main.async {
                self?.handleTermination(of: proc)
            }
        }

        stdout.fileHandleForReading.readabilityHandler = { [weak self] handle in
            self?.handleOutput(from: handle)
        }
        stderr.fileHandleForReading.readabilityHandler = { [weak self] handle in
            self?.handleOutput(from: handle)
        }

        do {
            try process.run()
            self.process = process
            isRunning = true
            appendLog("DSH started: \(normalized)")
        } catch {
            clearPipes()
            errorMessage = "Failed to start DSH: \(error.localizedDescription)"
            isRunning = false
        }
    }

    func restart(command: String, maxLogLines: Int = 200) {
        stop { [weak self] in
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                self?.start(command: command, maxLogLines: maxLogLines)
            }
        }
    }

    func stop(completion: (() -> Void)? = nil) {
        intentionalStop = true
        let proc = process
        process = nil
        clearPipes()
        if let proc, proc.isRunning {
            proc.gracefulTerminate {
                DispatchQueue.main.async { completion?() }
            }
        } else {
            completion?()
        }
        isRunning = false
        advertisedWebURL = nil
    }

    // MARK: - Private

    private func handleTermination(of proc: Process) {
        guard process === proc else { return }
        clearPipes()
        process = nil
        let wasIntentional = intentionalStop
        isRunning = false
        if !wasIntentional, proc.terminationStatus != 0 {
            if errorMessage == nil {
                errorMessage = "DSH exited unexpectedly (status \(proc.terminationStatus))."
            }
        }
        intentionalStop = false
    }

    private func handleOutput(from handle: FileHandle) {
        let data = handle.availableData
        guard !data.isEmpty else { return }
        guard let string = String(data: data, encoding: .utf8) else { return }
        for line in string.components(separatedBy: .newlines).filter({ !$0.isEmpty }) {
            DispatchQueue.main.async { [weak self] in
                self?.appendLog(line)
            }
        }
    }

    private func appendLog(_ line: String) {
        recentLogs.append(line)
        if recentLogs.count > maxLogLines {
            recentLogs.removeFirst(recentLogs.count - maxLogLines)
        }
        if let url = DshLaunchCommand.advertisedWebURL(fromLogLine: line) {
            advertisedWebURL = url
        }
    }

    private func clearPipes() {
        stdoutPipe?.fileHandleForReading.readabilityHandler = nil
        stderrPipe?.fileHandleForReading.readabilityHandler = nil
        stdoutPipe = nil
        stderrPipe = nil
    }
}
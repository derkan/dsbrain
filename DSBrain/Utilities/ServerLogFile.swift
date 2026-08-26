import Foundation

/// Locates the ds4-server log file that backs what the popover shows, so the UI
/// can hand it to the user's default `.log` application.
enum ServerLogFile {
    /// Resolution order: the file currently tailed for an adopted server, then
    /// today's DSBrain log, then the most recent day-stamped log in `logDir`.
    /// Returns `nil` when nothing has been logged yet.
    static func resolve(tailedPath: String?, logDir: URL, date: Date = Date()) -> URL? {
        if let tailedPath {
            let url = URL(fileURLWithPath: PathExpanding.expandTilde(tailedPath))
            if FileManager.default.fileExists(atPath: url.path) { return url }
        }

        let today = FileLogger.todayLogPath(in: logDir, date: date)
        if FileManager.default.fileExists(atPath: today.path) { return today }

        return newestDayStampedLog(in: logDir)
    }

    /// Names are `yyyy-MM-dd-server.log`, so lexicographic order is chronological.
    private static func newestDayStampedLog(in logDir: URL) -> URL? {
        let names = (try? FileManager.default.contentsOfDirectory(atPath: logDir.path)) ?? []
        guard let newest = names.filter({ $0.hasSuffix("-server.log") }).max() else { return nil }
        return logDir.appendingPathComponent(newest)
    }
}

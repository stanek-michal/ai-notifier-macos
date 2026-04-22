import Foundation
import os

enum AppLogger {
    private static let log = Logger(subsystem: "com.mstanek.ainotifier", category: "main")
    private static let queue = DispatchQueue(label: "ainotifier.logger")

    private static let fileURL: URL = {
        let dir = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Logs/AINotifier")
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("ai-notifier.log")
    }()

    private static let iso = ISO8601DateFormatter()

    static func info(_ message: String) {
        log.info("\(message, privacy: .public)")
        write("INFO", message)
    }

    static func error(_ message: String) {
        log.error("\(message, privacy: .public)")
        write("ERROR", message)
    }

    private static func write(_ level: String, _ message: String) {
        let line = "[\(iso.string(from: Date()))] \(level) \(message)\n"
        queue.async {
            guard let data = line.data(using: .utf8) else { return }
            if FileManager.default.fileExists(atPath: fileURL.path) {
                if let handle = try? FileHandle(forWritingTo: fileURL) {
                    defer { try? handle.close() }
                    _ = try? handle.seekToEnd()
                    _ = try? handle.write(contentsOf: data)
                }
            } else {
                try? data.write(to: fileURL)
            }
        }
    }
}

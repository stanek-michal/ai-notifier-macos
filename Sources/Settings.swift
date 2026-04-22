import Foundation
import SwiftUI

final class AppSettings: ObservableObject {
    static let shared = AppSettings()

    @Published var binaryPath: String {
        didSet { UserDefaults.standard.set(binaryPath, forKey: K.binaryPath) }
    }
    @Published var pollPrompt: String {
        didSet { UserDefaults.standard.set(pollPrompt, forKey: K.pollPrompt) }
    }
    @Published var pollIntervalSeconds: Double {
        didSet { UserDefaults.standard.set(pollIntervalSeconds, forKey: K.pollIntervalSeconds) }
    }
    @Published var launchAtLogin: Bool {
        didSet { UserDefaults.standard.set(launchAtLogin, forKey: K.launchAtLogin) }
    }
    @Published var projectFolder: String {
        didSet { UserDefaults.standard.set(projectFolder, forKey: K.projectFolder) }
    }
    @Published var skipPermissions: Bool {
        didSet { UserDefaults.standard.set(skipPermissions, forKey: K.skipPermissions) }
    }

    private enum K {
        static let binaryPath = "binaryPath"
        static let pollPrompt = "pollPrompt"
        static let pollIntervalSeconds = "pollIntervalSeconds"
        static let launchAtLogin = "launchAtLogin"
        static let projectFolder = "projectFolder"
        static let skipPermissions = "skipPermissions"
    }

    private init() {
        let d = UserDefaults.standard
        self.binaryPath = d.string(forKey: K.binaryPath) ?? "claude"
        self.pollPrompt = d.string(forKey: K.pollPrompt) ?? "What's on my plate?"
        let stored = d.double(forKey: K.pollIntervalSeconds)
        self.pollIntervalSeconds = stored == 0 ? 3600 : stored
        self.launchAtLogin = d.bool(forKey: K.launchAtLogin)
        self.projectFolder = d.string(forKey: K.projectFolder)
            ?? FileManager.default.homeDirectoryForCurrentUser.path
        self.skipPermissions = d.bool(forKey: K.skipPermissions)
    }

    func snapshot() -> Snapshot {
        Snapshot(
            binaryPath: binaryPath,
            pollPrompt: pollPrompt,
            pollIntervalSeconds: pollIntervalSeconds,
            projectFolder: projectFolder,
            skipPermissions: skipPermissions
        )
    }

    struct Snapshot: Sendable {
        let binaryPath: String
        let pollPrompt: String
        let pollIntervalSeconds: Double
        let projectFolder: String
        let skipPermissions: Bool
    }
}

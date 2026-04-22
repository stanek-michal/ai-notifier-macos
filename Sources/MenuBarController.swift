import AppKit
import SwiftUI

@MainActor
final class MenuBarController: NSObject {
    private let statusItem: NSStatusItem
    private let poller: Poller
    private let stack: NotificationStack
    private var currentStatus: PollStatus = .idle
    private var settingsWindow: NSWindow?

    init(poller: Poller, stack: NotificationStack) {
        self.poller = poller
        self.stack = stack
        self.statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        super.init()
        configure()
        setStatus(.idle)
    }

    func setStatus(_ status: PollStatus) {
        currentStatus = status
        guard let button = statusItem.button else { return }
        let symbol: String
        switch status {
        case .idle, .ok: symbol = "bell"
        case .running: symbol = "bell.badge"
        case .error: symbol = "bell.slash"
        }
        button.image = NSImage(systemSymbolName: symbol, accessibilityDescription: "AI Notifier")
    }

    private func configure() {
        let menu = NSMenu()

        let pollItem = NSMenuItem(title: "Poll now", action: #selector(pollNow), keyEquivalent: "")
        pollItem.target = self
        menu.addItem(pollItem)

        let dismissItem = NSMenuItem(title: "Dismiss all notifications", action: #selector(dismissAll), keyEquivalent: "")
        dismissItem.target = self
        menu.addItem(dismissItem)

        menu.addItem(.separator())

        let settingsItem = NSMenuItem(title: "Settings…", action: #selector(openSettings), keyEquivalent: ",")
        settingsItem.target = self
        menu.addItem(settingsItem)

        menu.addItem(.separator())

        let logsItem = NSMenuItem(title: "Reveal logs in Finder", action: #selector(revealLogs), keyEquivalent: "")
        logsItem.target = self
        menu.addItem(logsItem)

        menu.addItem(.separator())

        let quitItem = NSMenuItem(title: "Quit AI Notifier", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        menu.addItem(quitItem)

        statusItem.menu = menu
    }

    @objc private func pollNow() {
        poller.pollNow()
    }

    @objc private func dismissAll() {
        stack.dismissAll()
    }

    @objc private func openSettings() {
        if settingsWindow == nil {
            let view = SettingsView().environmentObject(AppSettings.shared)
            let hosting = NSHostingController(rootView: view)
            let window = NSWindow(contentViewController: hosting)
            window.title = "AI Notifier Settings"
            window.styleMask = [.titled, .closable, .miniaturizable]
            window.isReleasedWhenClosed = false
            window.setContentSize(NSSize(width: 560, height: 420))
            window.center()
            settingsWindow = window
        }
        NSApp.activate(ignoringOtherApps: true)
        settingsWindow?.makeKeyAndOrderFront(nil)
    }

    @objc private func revealLogs() {
        let dir = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Logs/AINotifier")
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        NSWorkspace.shared.activateFileViewerSelecting([dir])
    }
}

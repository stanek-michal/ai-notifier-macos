import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var menuBar: MenuBarController!
    private var poller: Poller!
    private var stack: NotificationStack!

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)

        let settings = AppSettings.shared
        stack = NotificationStack()
        let differ = Differ()
        poller = Poller(settings: settings, differ: differ) { [weak self] item in
            Task { @MainActor in self?.stack.add(item) }
        } onStatus: { [weak self] status in
            Task { @MainActor in self?.menuBar.setStatus(status) }
        }
        menuBar = MenuBarController(poller: poller, stack: stack)
        poller.start()
    }

    func applicationWillTerminate(_ notification: Notification) {
        poller?.stop()
    }
}

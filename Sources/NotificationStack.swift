import AppKit

@MainActor
final class NotificationStack {
    private var panels: [NotificationPanel] = []
    private let maxPanels = 10
    private let rightMargin: CGFloat = 10
    private let topMargin: CGFloat = 6
    private let interPanelMargin: CGFloat = 6

    func add(_ item: NotificationItem) {
        let panel = NotificationPanel(item: item) { [weak self] p in
            self?.remove(p)
        }
        panels.append(panel)
        while panels.count > maxPanels {
            let oldest = panels.removeFirst()
            oldest.orderOut(nil)
            oldest.close()
        }
        relayout()
        panel.orderFrontRegardless()
    }

    func dismissAll() {
        for p in panels {
            p.orderOut(nil)
            p.close()
        }
        panels.removeAll()
    }

    var count: Int { panels.count }

    private func remove(_ panel: NotificationPanel) {
        panel.orderOut(nil)
        panel.close()
        panels.removeAll { $0 === panel }
        relayout()
    }

    private func relayout() {
        guard let screen = NSScreen.main else { return }
        let frame = screen.visibleFrame
        var y = frame.maxY - topMargin
        let x = frame.maxX - NotificationPanel.panelWidth - rightMargin

        for panel in panels {
            let h = panel.frame.height
            y -= h
            panel.setFrame(NSRect(x: x, y: y, width: NotificationPanel.panelWidth, height: h),
                           display: true, animate: false)
            y -= interPanelMargin
        }
    }
}

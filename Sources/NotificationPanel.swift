import AppKit
import SwiftUI

final class NotificationPanel: NSPanel {
    let item: NotificationItem
    private let onDismiss: (NotificationPanel) -> Void
    static let panelWidth: CGFloat = 360

    init(item: NotificationItem, onDismiss: @escaping (NotificationPanel) -> Void) {
        self.item = item
        self.onDismiss = onDismiss

        super.init(
            contentRect: NSRect(x: 0, y: 0, width: Self.panelWidth, height: 120),
            styleMask: [.nonactivatingPanel, .borderless, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )

        self.isFloatingPanel = true
        self.level = .statusBar
        self.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        self.hasShadow = true
        self.isMovable = false
        self.hidesOnDeactivate = false
        self.isOpaque = false
        self.backgroundColor = .clear
        self.becomesKeyOnlyIfNeeded = true
        self.animationBehavior = .utilityWindow

        let root = NotificationView(item: item, onDismiss: { [weak self] in
            guard let self else { return }
            self.onDismiss(self)
        })
            .frame(width: Self.panelWidth)

        let hosting = NSHostingView(rootView: root)
        hosting.translatesAutoresizingMaskIntoConstraints = true
        hosting.autoresizingMask = [.width, .height]
        hosting.frame = NSRect(x: 0, y: 0, width: Self.panelWidth, height: 120)
        self.contentView = hosting

        hosting.layoutSubtreeIfNeeded()
        let fitting = hosting.fittingSize
        let height = max(90, fitting.height)
        self.setContentSize(NSSize(width: Self.panelWidth, height: height))
    }

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}

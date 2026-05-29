import AppKit
import SwiftUI

private let app = NSApplication.shared
private let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var window: FloatingPanel?
    private let model = FolderNavigatorModel()

    func applicationDidFinishLaunching(_ notification: Notification) {
        let content = RootView(model: model)
        let panel = FloatingPanel(
            contentRect: FloatingPanel.startupBubbleFrame(size: CGFloat(model.bubbleSize))
        )
        panel.contentView = NSHostingView(rootView: content.environment(\.floatingPanel, panel))
        panel.constrainToVisibleScreen()
        panel.orderFrontRegardless()
        panel.makeKey()
        window = panel
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }
}

final class FloatingPanel: NSPanel {
    static func startupBubbleFrame(size: CGFloat) -> NSRect {
        let screenFrame = NSScreen.main?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1200, height: 800)
        return NSRect(
            x: screenFrame.minX + 64,
            y: screenFrame.maxY - 112,
            width: size,
            height: size
        )
    }

    init(contentRect: NSRect) {
        super.init(
            contentRect: contentRect,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        level = .floating
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
        isMovableByWindowBackground = true
        acceptsMouseMovedEvents = true
    }

    func constrainToVisibleScreen() {
        let screenFrame = screen?.visibleFrame ?? NSScreen.main?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1200, height: 800)
        var frame = frame
        frame.origin.x = min(max(frame.origin.x, screenFrame.minX + 12), screenFrame.maxX - frame.width - 12)
        frame.origin.y = min(max(frame.origin.y, screenFrame.minY + 12), screenFrame.maxY - frame.height - 12)
        setFrame(frame, display: true)
    }

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}

private struct FloatingPanelKey: EnvironmentKey {
    static let defaultValue: FloatingPanel? = nil
}

extension EnvironmentValues {
    var floatingPanel: FloatingPanel? {
        get { self[FloatingPanelKey.self] }
        set { self[FloatingPanelKey.self] = newValue }
    }
}

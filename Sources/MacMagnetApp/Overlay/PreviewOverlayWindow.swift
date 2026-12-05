import AppKit

@MainActor
final class PreviewOverlayWindow {
    private let panel: NSPanel
    private let highlightView: NSView
    private var lastFrame: CGRect?

    init() {
        let panel = NSPanel(
            contentRect: .zero,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.ignoresMouseEvents = true
        panel.level = .floating
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        panel.animationBehavior = .none

        let view = NSView(frame: .zero)
        view.wantsLayer = true
        view.layer?.cornerRadius = 12
        view.layer?.borderWidth = 2
        view.layer?.backgroundColor = NSColor.controlAccentColor.withAlphaComponent(0.18).cgColor
        view.layer?.borderColor = NSColor.controlAccentColor.withAlphaComponent(0.75).cgColor
        panel.contentView = view

        self.panel = panel
        self.highlightView = view
    }

    func show(at appKitFrame: CGRect) {
        guard appKitFrame.width > 0, appKitFrame.height > 0 else {
            hide()
            return
        }

        // Refresh accent color dynamically in case system appearance changed
        highlightView.layer?.backgroundColor = NSColor.controlAccentColor.withAlphaComponent(0.18).cgColor
        highlightView.layer?.borderColor = NSColor.controlAccentColor.withAlphaComponent(0.75).cgColor

        if lastFrame != appKitFrame {
            panel.setFrame(appKitFrame, display: true, animate: false)
            highlightView.frame = CGRect(origin: .zero, size: appKitFrame.size)
            lastFrame = appKitFrame
        }

        if !panel.isVisible {
            panel.orderFrontRegardless()
        }
    }

    func hide() {
        lastFrame = nil
        if panel.isVisible {
            panel.orderOut(nil)
        }
    }
}

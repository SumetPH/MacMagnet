import AppKit
import SwiftUI

@MainActor
final class StatusBarController: NSObject {
    private let statusItem: NSStatusItem
    private let popover: NSPopover
    private let appState: AppState

    init(appState: AppState) {
        self.appState = appState
        self.statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        self.popover = NSPopover()
        super.init()

        configureStatusItem()
        configurePopover()
    }

    func setVisible(_ visible: Bool) {
        if !visible {
            closePopover()
        }
        statusItem.isVisible = visible
    }

    func closePopover() {
        if popover.isShown {
            popover.performClose(nil)
        }
    }

    private func configureStatusItem() {
        guard let button = statusItem.button else { return }
        if let image = NSImage(systemSymbolName: "macwindow.on.rectangle", accessibilityDescription: "MacMagnet") {
            image.isTemplate = true
            button.image = image
        } else {
            button.title = "MM"
        }
        button.toolTip = "MacMagnet"
        button.target = self
        button.action = #selector(togglePopover(_:))
    }

    private func configurePopover() {
        popover.behavior = .transient
        popover.animates = true

        let rootView = PopoverView(
            appState: appState,
            settingsStore: appState.settingsStore,
            permissionMonitor: appState.permissionMonitor,
            launchAtStartup: appState.launchAtStartup,
            onClosePopover: { [weak self] in
                self?.closePopover()
            }
        )
        popover.contentViewController = NSHostingController(rootView: rootView)
    }

    @objc private func togglePopover(_ sender: AnyObject?) {
        if popover.isShown {
            closePopover()
            return
        }
        guard let button = statusItem.button else { return }
        appState.permissionMonitor.refresh()
        appState.launchAtStartup.refresh()
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        popover.contentViewController?.view.window?.makeKey()
    }
}

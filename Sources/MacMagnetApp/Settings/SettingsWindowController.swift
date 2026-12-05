import AppKit
import SwiftUI

struct SettingsContainerView: View {
    @ObservedObject var appState: AppState

    var body: some View {
        TabView {
            SnapZonesTabView(settingsStore: appState.settingsStore)
                .tabItem {
                    Label("Snap Zones", systemImage: "rectangle.split.2x2")
                }

            GeneralTabView(
                appState: appState,
                settingsStore: appState.settingsStore,
                permissionMonitor: appState.permissionMonitor,
                launchAtStartup: appState.launchAtStartup
            )
            .tabItem {
                Label("General", systemImage: "gearshape")
            }
        }
        .frame(minWidth: 680, minHeight: 500)
    }
}

@MainActor
final class SettingsWindowController: NSObject, NSWindowDelegate {
    private let appState: AppState
    private var window: NSWindow?

    init(appState: AppState) {
        self.appState = appState
        super.init()
    }

    func showWindow() {
        let targetWindow: NSWindow
        if let existing = window {
            targetWindow = existing
        } else {
            let hostingController = NSHostingController(
                rootView: SettingsContainerView(appState: appState)
            )
            let newWindow = NSWindow(contentViewController: hostingController)
            newWindow.title = "MacMagnet Settings"
            newWindow.styleMask = [.titled, .closable, .miniaturizable, .resizable]
            newWindow.setContentSize(NSSize(width: 740, height: 540))
            newWindow.minSize = NSSize(width: 680, height: 500)
            newWindow.isReleasedWhenClosed = false
            newWindow.center()
            newWindow.delegate = self
            self.window = newWindow
            targetWindow = newWindow
        }

        appState.permissionMonitor.refresh()
        appState.launchAtStartup.refresh()

        NSApp.activate(ignoringOtherApps: true)
        targetWindow.makeKeyAndOrderFront(nil)
        targetWindow.orderFrontRegardless()
    }
}

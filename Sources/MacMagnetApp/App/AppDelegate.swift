import AppKit
import Foundation

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let singleInstanceGuard = SingleInstanceGuard()
    private var appState: AppState?
    private var statusBarController: StatusBarController?
    private var settingsWindowController: SettingsWindowController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        guard SingleInstanceGuard.ensurePrimaryInstance() else {
            NSApp.terminate(nil)
            return
        }

        NSApp.setActivationPolicy(.accessory)

        let state = AppState()
        let statusBar = StatusBarController(appState: state)
        let settingsController = SettingsWindowController(appState: state)

        state.onOpenSettings = { [weak settingsController] in
            settingsController?.showWindow()
        }
        state.onMenuBarVisibilityChanged = { [weak statusBar] visible in
            statusBar?.setVisible(visible)
        }
        state.onQuitRequested = {
            NSApp.terminate(nil)
        }

        singleInstanceGuard.observeReopenRequests { [weak settingsController] in
            settingsController?.showWindow()
        }

        self.appState = state
        self.statusBarController = statusBar
        self.settingsWindowController = settingsController

        state.start()
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        settingsWindowController?.showWindow()
        return true
    }

    func applicationWillTerminate(_ notification: Notification) {
        singleInstanceGuard.stopObserving()
        appState?.stop()
    }
}

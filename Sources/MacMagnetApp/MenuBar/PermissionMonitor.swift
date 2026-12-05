import AppKit
import Combine
import Foundation

@MainActor
final class AccessibilityPermissionMonitor: ObservableObject {
    @Published private(set) var isTrusted: Bool

    private var pollTimer: Timer?
    private var workspaceObserver: NSObjectProtocol?
    private var appActiveObserver: NSObjectProtocol?

    init() {
        self.isTrusted = AccessibilityService.isTrusted(prompt: false)
    }

    func start() {
        refresh()

        if pollTimer == nil {
            pollTimer = Timer.scheduledTimer(withTimeInterval: 1.5, repeats: true) { [weak self] _ in
                Task { @MainActor [weak self] in
                    self?.refresh()
                }
            }
        }

        if workspaceObserver == nil {
            workspaceObserver = NSWorkspace.shared.notificationCenter.addObserver(
                forName: NSWorkspace.didActivateApplicationNotification,
                object: nil,
                queue: .main
            ) { [weak self] _ in
                Task { @MainActor [weak self] in
                    self?.refresh()
                }
            }
        }

        if appActiveObserver == nil {
            appActiveObserver = NotificationCenter.default.addObserver(
                forName: NSApplication.didBecomeActiveNotification,
                object: nil,
                queue: .main
            ) { [weak self] _ in
                Task { @MainActor [weak self] in
                    self?.refresh()
                }
            }
        }
    }

    func stop() {
        pollTimer?.invalidate()
        pollTimer = nil
        if let workspaceObserver {
            NSWorkspace.shared.notificationCenter.removeObserver(workspaceObserver)
            self.workspaceObserver = nil
        }
        if let appActiveObserver {
            NotificationCenter.default.removeObserver(appActiveObserver)
            self.appActiveObserver = nil
        }
    }

    func refresh() {
        let trusted = AccessibilityService.isTrusted(prompt: false)
        if trusted != isTrusted {
            isTrusted = trusted
        }
    }

    func requestPermissionAndOpenSettings() {
        _ = AccessibilityService.isTrusted(prompt: true)
        openAccessibilitySettings()
        refresh()
    }

    func openAccessibilitySettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }

    func openDesktopAndDockSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.Desktop-Settings.extension") {
            NSWorkspace.shared.open(url)
        }
    }
}

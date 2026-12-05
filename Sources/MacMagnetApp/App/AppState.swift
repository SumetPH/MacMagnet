import AppKit
import Combine
import Foundation
import MacMagnetCore

@MainActor
final class AppState: ObservableObject {
    enum EngineStatus: Equatable {
        case active
        case paused
        case accessibilityPermissionRequired

        var title: String {
            switch self {
            case .active: "Active"
            case .paused: "Paused"
            case .accessibilityPermissionRequired: "Accessibility Permission Required"
            }
        }
    }

    let settingsStore: SettingsStore
    let permissionMonitor: AccessibilityPermissionMonitor
    let launchAtStartup: LaunchAtStartupService
    let snapController: SnapController

    @Published private(set) var engineStatus: EngineStatus = .accessibilityPermissionRequired

    var onOpenSettings: (() -> Void)?
    var onMenuBarVisibilityChanged: ((Bool) -> Void)?
    var onQuitRequested: (() -> Void)?

    private var cancellables: Set<AnyCancellable> = []

    init(
        settingsStore: SettingsStore = SettingsStore(),
        permissionMonitor: AccessibilityPermissionMonitor = AccessibilityPermissionMonitor(),
        launchAtStartup: LaunchAtStartupService = LaunchAtStartupService()
    ) {
        self.settingsStore = settingsStore
        self.permissionMonitor = permissionMonitor
        self.launchAtStartup = launchAtStartup
        self.snapController = SnapController(settingsStore: settingsStore)

        bindState()
    }

    func start() {
        permissionMonitor.start()
        launchAtStartup.refresh()
        reconcileEngineState()
        onMenuBarVisibilityChanged?(settingsStore.settings.showMenuBarIcon)
    }

    func stop() {
        snapController.stop()
        permissionMonitor.stop()
    }

    func setSnappingEnabled(_ enabled: Bool) {
        settingsStore.update { $0.isSnappingEnabled = enabled }
    }

    func setShowMenuBarIcon(_ visible: Bool) {
        settingsStore.update { $0.showMenuBarIcon = visible }
    }

    func hideMenuBarIconWithGuidance() {
        let alert = NSAlert()
        alert.alertStyle = .informational
        alert.messageText = "Menu Bar Icon Hidden"
        alert.informativeText = "MacMagnet will keep running in the background. To open Settings again or restore the menu bar icon, launch MacMagnet from Spotlight or Applications."
        alert.addButton(withTitle: "Hide Icon")
        alert.addButton(withTitle: "Cancel")

        NSApp.activate(ignoringOtherApps: true)
        let response = alert.runModal()
        if response == .alertFirstButtonReturn {
            setShowMenuBarIcon(false)
        }
    }

    func openSettings() {
        onOpenSettings?()
    }

    func quitApp() {
        onQuitRequested?()
    }

    private func bindState() {
        settingsStore.$settings
            .receive(on: RunLoop.main)
            .sink { [weak self] newSettings in
                guard let self else { return }
                self.reconcileEngineState()
                self.onMenuBarVisibilityChanged?(newSettings.showMenuBarIcon)
            }
            .store(in: &cancellables)

        permissionMonitor.$isTrusted
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                self?.reconcileEngineState()
            }
            .store(in: &cancellables)
    }

    private func reconcileEngineState() {
        if !permissionMonitor.isTrusted {
            snapController.stop()
            engineStatus = .accessibilityPermissionRequired
            return
        }

        if settingsStore.settings.isSnappingEnabled {
            _ = snapController.start()
            engineStatus = .active
        } else {
            snapController.stop()
            engineStatus = .paused
        }
    }
}

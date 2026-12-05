import Foundation
import ServiceManagement

@MainActor
final class LaunchAtStartupService: ObservableObject {
    @Published private(set) var isEnabled: Bool = false
    @Published var lastErrorMessage: String?

    init() {
        refresh()
    }

    var isRunningFromAppBundle: Bool {
        Bundle.main.bundleURL.pathExtension.lowercased() == "app"
    }

    func refresh() {
        let status = SMAppService.mainApp.status
        isEnabled = (status == .enabled)
    }

    func setEnabled(_ enable: Bool) {
        lastErrorMessage = nil

        guard isRunningFromAppBundle else {
            lastErrorMessage = "Launch at Startup requires running MacMagnet from MacMagnet.app."
            refresh()
            return
        }

        do {
            if enable {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            lastErrorMessage = "Unable to update Launch at Startup: \(error.localizedDescription)"
        }

        refresh()
    }
}

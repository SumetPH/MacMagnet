import AppKit
import Foundation

@MainActor
final class SingleInstanceGuard {
    static let reopenNotificationName = Notification.Name("com.macmagnet.app.reopenSettings")

    private var observer: NSObjectProtocol?

    /// Returns `true` if this process is the sole running instance.
    /// If another instance with the same bundle identifier is already running, notifies it to open Settings
    /// and returns `false` so the caller can terminate cleanly.
    static func ensurePrimaryInstance() -> Bool {
        guard let bundleID = Bundle.main.bundleIdentifier, !bundleID.isEmpty else {
            return true
        }

        let currentPID = ProcessInfo.processInfo.processIdentifier
        let running = NSRunningApplication.runningApplications(withBundleIdentifier: bundleID)
            .filter { $0.processIdentifier != currentPID && !$0.isTerminated }

        guard let existing = running.first else {
            return true
        }

        DistributedNotificationCenter.default().postNotificationName(
            reopenNotificationName,
            object: bundleID,
            userInfo: nil,
            deliverImmediately: true
        )
        existing.activate(options: [.activateAllWindows])
        return false
    }

    func observeReopenRequests(handler: @escaping @MainActor () -> Void) {
        guard let bundleID = Bundle.main.bundleIdentifier, !bundleID.isEmpty else {
            return
        }

        observer = DistributedNotificationCenter.default().addObserver(
            forName: Self.reopenNotificationName,
            object: bundleID,
            queue: .main
        ) { _ in
            Task { @MainActor in
                handler()
            }
        }
    }

    func stopObserving() {
        if let observer {
            DistributedNotificationCenter.default().removeObserver(observer)
            self.observer = nil
        }
    }
}

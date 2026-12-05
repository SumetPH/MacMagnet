import AppKit
import Foundation
import MacMagnetCore

@MainActor
final class SnapController {
    private enum DragState {
        case idle
        case candidate(window: AccessibilityWindow, initialFrameAX: CGRect)
        case dragging(
            window: AccessibilityWindow,
            preDragSize: CGSize,
            activeZone: SnapZone?,
            activeTargetFrameAppKit: CGRect?,
            activeVisibleFrameAX: CGRect?
        )
    }

    private let settingsStore: SettingsStore
    private let accessibilityService: AccessibilityService
    private let unsnapTracker: UnsnapTracker
    private let previewOverlay: PreviewOverlayWindow
    private var dragMonitor: DragMonitor?

    private var state: DragState = .idle
    private let positionMutationThreshold: CGFloat = 2.0

    var isMonitoring: Bool {
        dragMonitor?.isRunning ?? false
    }

    init(
        settingsStore: SettingsStore,
        accessibilityService: AccessibilityService = AccessibilityService(),
        unsnapTracker: UnsnapTracker = UnsnapTracker(),
        previewOverlay: PreviewOverlayWindow = PreviewOverlayWindow()
    ) {
        self.settingsStore = settingsStore
        self.accessibilityService = accessibilityService
        self.unsnapTracker = unsnapTracker
        self.previewOverlay = previewOverlay
    }

    @discardableResult
    func start() -> Bool {
        guard AccessibilityService.isTrusted(prompt: false) else {
            stop()
            return false
        }

        if let monitor = dragMonitor, monitor.isRunning {
            return true
        }

        let monitor = DragMonitor { [weak self] kind, locationAX in
            MainActor.assumeIsolated {
                self?.handleDragEvent(kind: kind, locationAX: locationAX)
            }
        }

        if monitor.start() {
            dragMonitor = monitor
            return true
        }
        return false
    }

    func stop() {
        dragMonitor?.stop()
        dragMonitor = nil
        resetDragState()
    }

    // MARK: - Event Handling

    private func handleDragEvent(kind: DragMonitor.EventKind, locationAX: CGPoint) {
        switch kind {
        case .leftMouseDown:
            handleMouseDown(at: locationAX)
        case .leftMouseDragged:
            handleMouseDragged(at: locationAX)
        case .leftMouseUp:
            handleMouseUp(at: locationAX)
        }
    }

    private func handleMouseDown(at locationAX: CGPoint) {
        resetDragState()

        guard settingsStore.settings.isSnappingEnabled else { return }
        guard let window = accessibilityService.windowAt(pointAX: locationAX),
              accessibilityService.isEligibleWindow(window),
              let initialFrameAX = accessibilityService.frameAX(of: window) else {
            return
        }

        state = .candidate(window: window, initialFrameAX: initialFrameAX)
    }

    private func handleMouseDragged(at locationAX: CGPoint) {
        guard settingsStore.settings.isSnappingEnabled else {
            resetDragState()
            return
        }

        switch state {
        case .idle:
            return

        case .candidate(let window, let initialFrameAX):
            guard let currentFrameAX = accessibilityService.frameAX(of: window) else {
                resetDragState()
                return
            }

            let dx = abs(currentFrameAX.origin.x - initialFrameAX.origin.x)
            let dy = abs(currentFrameAX.origin.y - initialFrameAX.origin.y)
            guard dx >= positionMutationThreshold || dy >= positionMutationThreshold else {
                // Window has not moved yet (e.g., text selection or slider drag)
                return
            }

            var preDragSize = currentFrameAX.size
            if settingsStore.settings.restoreSizeOnUnsnap {
                if let restoredSize = unsnapTracker.consumeIfEligible(for: window.identity, currentSize: currentFrameAX.size) {
                    let restoredOrigin = UnsnapMath.restoredOriginAX(
                        cursorAX: locationAX,
                        currentFrameAX: currentFrameAX,
                        originalSize: restoredSize
                    )
                    accessibilityService.setOriginAndSizeAX(
                        origin: restoredOrigin,
                        size: restoredSize,
                        for: window
                    )
                    preDragSize = restoredSize
                }
            } else {
                unsnapTracker.clear(for: window.identity)
            }

            state = .dragging(
                window: window,
                preDragSize: preDragSize,
                activeZone: nil,
                activeTargetFrameAppKit: nil,
                activeVisibleFrameAX: nil
            )
            evaluateActiveZone(at: locationAX)

        case .dragging:
            evaluateActiveZone(at: locationAX)
        }
    }

    private func handleMouseUp(at _: CGPoint) {
        defer { resetDragState() }

        guard case .dragging(
            let window,
            let preDragSize,
            let activeZone,
            let targetAppKit,
            let visibleAX
        ) = state,
              activeZone != nil,
              let targetAppKit,
              let primaryMaxY = primaryScreenMaxY() else {
            return
        }

        let targetAX = CoordinateConverter.appKitToAccessibility(
            rect: targetAppKit,
            primaryScreenMaxY: primaryMaxY
        )

        if let appliedFrameAX = accessibilityService.setFrameAX(
            targetAX,
            for: window,
            clampingWithin: visibleAX
        ) {
            unsnapTracker.recordSnap(
                for: window.identity,
                originalSize: preDragSize,
                snappedFrameAX: appliedFrameAX
            )
        }
    }

    private func evaluateActiveZone(at locationAX: CGPoint) {
        guard case .dragging(let window, let preDragSize, _, _, _) = state else { return }
        guard let primaryMaxY = primaryScreenMaxY() else {
            previewOverlay.hide()
            return
        }

        let locationAppKit = CoordinateConverter.accessibilityToAppKit(
            point: locationAX,
            primaryScreenMaxY: primaryMaxY
        )

        guard let screen = screenContaining(appKitPoint: locationAppKit) else {
            state = .dragging(
                window: window,
                preDragSize: preDragSize,
                activeZone: nil,
                activeTargetFrameAppKit: nil,
                activeVisibleFrameAX: nil
            )
            previewOverlay.hide()
            return
        }

        let settings = settingsStore.settings
        guard let zone = ZoneDetector.detectZone(
            at: locationAppKit,
            in: screen.visibleFrame,
            screenFrame: screen.frame,
            settings: settings
        ) else {
            state = .dragging(
                window: window,
                preDragSize: preDragSize,
                activeZone: nil,
                activeTargetFrameAppKit: nil,
                activeVisibleFrameAX: nil
            )
            previewOverlay.hide()
            return
        }

        let rule = settings.rule(for: zone)
        let targetAppKit = SnapFrameCalculator.targetFrame(for: rule, in: screen.visibleFrame)
        let visibleAX = CoordinateConverter.appKitToAccessibility(
            rect: screen.visibleFrame,
            primaryScreenMaxY: primaryMaxY
        )

        state = .dragging(
            window: window,
            preDragSize: preDragSize,
            activeZone: zone,
            activeTargetFrameAppKit: targetAppKit,
            activeVisibleFrameAX: visibleAX
        )

        if settings.showPreviewOverlay {
            previewOverlay.show(at: targetAppKit)
        } else {
            previewOverlay.hide()
        }
    }

    private func resetDragState() {
        state = .idle
        previewOverlay.hide()
    }

    private func primaryScreenMaxY() -> CGFloat? {
        // NSScreen.screens[0] is always the primary display with origin (0, 0).
        NSScreen.screens.first?.frame.maxY
    }

    private func screenContaining(appKitPoint point: CGPoint) -> NSScreen? {
        for screen in NSScreen.screens {
            let f = screen.frame
            if point.x >= f.minX && point.x <= f.maxX && point.y >= f.minY && point.y <= f.maxY {
                return screen
            }
        }
        return nil
    }
}

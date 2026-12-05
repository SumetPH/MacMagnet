import CoreGraphics
import Foundation

final class DragMonitor: @unchecked Sendable {
    enum EventKind: Sendable {
        case leftMouseDown
        case leftMouseDragged
        case leftMouseUp
    }

    private var eventTap: CFMachPort?
    private var runLoopSource: CFRunLoopSource?
    private let handler: @Sendable (EventKind, CGPoint) -> Void

    private(set) var isRunning = false

    init(handler: @escaping @Sendable (EventKind, CGPoint) -> Void) {
        self.handler = handler
    }

    deinit {
        stop()
    }

    @discardableResult
    func start() -> Bool {
        guard !isRunning else { return true }

        let mask: CGEventMask =
            (1 << CGEventType.leftMouseDown.rawValue) |
            (1 << CGEventType.leftMouseDragged.rawValue) |
            (1 << CGEventType.leftMouseUp.rawValue)

        let userInfo = Unmanaged.passUnretained(self).toOpaque()

        guard let tap = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: .listenOnly,
            eventsOfInterest: mask,
            callback: { _, type, event, refcon in
                guard let refcon else {
                    return Unmanaged.passUnretained(event)
                }
                let monitor = Unmanaged<DragMonitor>.fromOpaque(refcon).takeUnretainedValue()
                monitor.handleTapEvent(type: type, event: event)
                return Unmanaged.passUnretained(event)
            },
            userInfo: userInfo
        ) else {
            return false
        }

        let source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)

        eventTap = tap
        runLoopSource = source
        isRunning = true
        return true
    }

    func stop() {
        guard isRunning else { return }
        if let tap = eventTap {
            CGEvent.tapEnable(tap: tap, enable: false)
            CFMachPortInvalidate(tap)
        }
        if let source = runLoopSource {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes)
        }
        eventTap = nil
        runLoopSource = nil
        isRunning = false
    }

    private func handleTapEvent(type: CGEventType, event: CGEvent) {
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            if let tap = eventTap {
                CGEvent.tapEnable(tap: tap, enable: true)
            }
            return
        }

        let location = event.location
        let kind: EventKind
        switch type {
        case .leftMouseDown:
            kind = .leftMouseDown
        case .leftMouseDragged:
            kind = .leftMouseDragged
        case .leftMouseUp:
            kind = .leftMouseUp
        default:
            return
        }

        let callback = handler
        DispatchQueue.main.async {
            callback(kind, location)
        }
    }
}

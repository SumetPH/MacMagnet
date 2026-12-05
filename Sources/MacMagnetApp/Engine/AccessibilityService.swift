import AppKit
import ApplicationServices
import Foundation
import MacMagnetCore

final class WindowIdentity: Hashable, @unchecked Sendable {
    let pid: pid_t
    let element: AXUIElement
    private let cachedHash: CFHashCode

    init(pid: pid_t, element: AXUIElement) {
        self.pid = pid
        self.element = element
        self.cachedHash = CFHash(element)
    }

    static func == (lhs: WindowIdentity, rhs: WindowIdentity) -> Bool {
        lhs.pid == rhs.pid && CFEqual(lhs.element, rhs.element)
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(pid)
        hasher.combine(cachedHash)
    }
}

struct AccessibilityWindow {
    let element: AXUIElement
    let appElement: AXUIElement
    let pid: pid_t
    let identity: WindowIdentity

    init(element: AXUIElement, pid: pid_t) {
        self.element = element
        self.appElement = AXUIElementCreateApplication(pid)
        self.pid = pid
        self.identity = WindowIdentity(pid: pid, element: element)
    }
}

@MainActor
final class AccessibilityService {
    private static let enhancedUIAttribute = "AXEnhancedUserInterface" as CFString
    private static let fullScreenAttribute = "AXFullScreen" as CFString

    static func isTrusted(prompt: Bool = false) -> Bool {
        if prompt {
            let key = "AXTrustedCheckOptionPrompt" as CFString
            let options = [key: kCFBooleanTrue] as CFDictionary
            return AXIsProcessTrustedWithOptions(options)
        }
        return AXIsProcessTrusted()
    }

    func windowAt(pointAX: CGPoint) -> AccessibilityWindow? {
        let systemWide = AXUIElementCreateSystemWide()
        var hitElement: AXUIElement?
        let result = AXUIElementCopyElementAtPosition(
            systemWide,
            Float(pointAX.x),
            Float(pointAX.y),
            &hitElement
        )

        if result == .success, let hit = hitElement, let resolved = resolveWindow(from: hit) {
            return resolved
        }

        // Fallback to frontmost application's focused window
        if let frontmostPID = NSWorkspace.shared.frontmostApplication?.processIdentifier {
            let appElement = AXUIElementCreateApplication(frontmostPID)
            var focusedValue: CFTypeRef?
            if AXUIElementCopyAttributeValue(appElement, kAXFocusedWindowAttribute as CFString, &focusedValue) == .success,
               let focused = focusedValue,
               CFGetTypeID(focused) == AXUIElementGetTypeID() {
                let windowElement = unsafeDowncast(focused, to: AXUIElement.self)
                return AccessibilityWindow(element: windowElement, pid: frontmostPID)
            }
        }

        return nil
    }

    func isEligibleWindow(_ window: AccessibilityWindow) -> Bool {
        // Ignore native full-screen windows
        if let isFullScreen = boolAttribute(Self.fullScreenAttribute, on: window.element), isFullScreen {
            return false
        }

        // Ignore non-standard overlays/popovers/sheets
        if let subrole = stringAttribute(kAXSubroleAttribute as CFString, on: window.element) {
            let disallowedSubroles: Set<String> = [
                kAXSystemDialogSubrole as String,
                kAXFloatingWindowSubrole as String,
                kAXUnknownSubrole as String,
                "AXSheet",
                "AXPopover"
            ]
            if disallowedSubroles.contains(subrole) {
                return false
            }
        }

        // Window must allow setting both position and size
        var positionSettable = DarwinBoolean(false)
        var sizeSettable = DarwinBoolean(false)
        let posErr = AXUIElementIsAttributeSettable(window.element, kAXPositionAttribute as CFString, &positionSettable)
        let sizeErr = AXUIElementIsAttributeSettable(window.element, kAXSizeAttribute as CFString, &sizeSettable)

        return posErr == .success && sizeErr == .success && positionSettable.boolValue && sizeSettable.boolValue
    }

    func frameAX(of window: AccessibilityWindow) -> CGRect? {
        guard let origin = pointAttribute(kAXPositionAttribute as CFString, on: window.element),
              let size = sizeAttribute(kAXSizeAttribute as CFString, on: window.element) else {
            return nil
        }
        return CGRect(origin: origin, size: size)
    }

    @discardableResult
    func setFrameAX(
        _ targetFrameAX: CGRect,
        for window: AccessibilityWindow,
        clampingWithin visibleFrameAX: CGRect?
    ) -> CGRect? {
        let hadEnhancedUI = boolAttribute(Self.enhancedUIAttribute, on: window.appElement) == true
        if hadEnhancedUI {
            AXUIElementSetAttributeValue(window.appElement, Self.enhancedUIAttribute, kCFBooleanFalse)
        }
        defer {
            if hadEnhancedUI {
                AXUIElementSetAttributeValue(window.appElement, Self.enhancedUIAttribute, kCFBooleanTrue)
            }
        }

        // Size -> Position -> Size handles cross-monitor DPI and constraint jumps reliably
        setSize(targetFrameAX.size, on: window.element)
        setPosition(targetFrameAX.origin, on: window.element)
        setSize(targetFrameAX.size, on: window.element)

        guard let actualFrame = frameAX(of: window) else {
            return targetFrameAX
        }

        if let visibleFrameAX {
            let clamped = SnapFrameCalculator.clampOrigin(actualFrame, within: visibleFrameAX)
            if abs(clamped.origin.x - actualFrame.origin.x) >= 1 || abs(clamped.origin.y - actualFrame.origin.y) >= 1 {
                setPosition(clamped.origin, on: window.element)
                return frameAX(of: window) ?? clamped
            }
        }

        return actualFrame
    }

    func setOriginAndSizeAX(origin: CGPoint, size: CGSize, for window: AccessibilityWindow) {
        let hadEnhancedUI = boolAttribute(Self.enhancedUIAttribute, on: window.appElement) == true
        if hadEnhancedUI {
            AXUIElementSetAttributeValue(window.appElement, Self.enhancedUIAttribute, kCFBooleanFalse)
        }
        defer {
            if hadEnhancedUI {
                AXUIElementSetAttributeValue(window.appElement, Self.enhancedUIAttribute, kCFBooleanTrue)
            }
        }

        setSize(size, on: window.element)
        setPosition(origin, on: window.element)
    }

    // MARK: - Private Helpers

    private func resolveWindow(from element: AXUIElement) -> AccessibilityWindow? {
        var pid: pid_t = 0
        guard AXUIElementGetPid(element, &pid) == .success, pid != 0 else {
            return nil
        }

        // Direct kAXWindowAttribute if available
        var windowRef: CFTypeRef?
        if AXUIElementCopyAttributeValue(element, kAXWindowAttribute as CFString, &windowRef) == .success,
           let ref = windowRef,
           CFGetTypeID(ref) == AXUIElementGetTypeID() {
            let winEl = unsafeDowncast(ref, to: AXUIElement.self)
            return AccessibilityWindow(element: winEl, pid: pid)
        }

        // Climb parent chain up to AXWindow
        var current: AXUIElement = element
        for _ in 0..<12 {
            if stringAttribute(kAXRoleAttribute as CFString, on: current) == (kAXWindowRole as String) {
                return AccessibilityWindow(element: current, pid: pid)
            }
            var parentRef: CFTypeRef?
            guard AXUIElementCopyAttributeValue(current, kAXParentAttribute as CFString, &parentRef) == .success,
                  let ref = parentRef,
                  CFGetTypeID(ref) == AXUIElementGetTypeID() else {
                break
            }
            current = unsafeDowncast(ref, to: AXUIElement.self)
        }

        return nil
    }

    private func stringAttribute(_ attribute: CFString, on element: AXUIElement) -> String? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, attribute, &value) == .success else {
            return nil
        }
        return value as? String
    }

    private func boolAttribute(_ attribute: CFString, on element: AXUIElement) -> Bool? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, attribute, &value) == .success else {
            return nil
        }
        return (value as? NSNumber)?.boolValue
    }

    private func pointAttribute(_ attribute: CFString, on element: AXUIElement) -> CGPoint? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, attribute, &value) == .success,
              let ref = value,
              CFGetTypeID(ref) == AXValueGetTypeID() else {
            return nil
        }
        let axValue = unsafeDowncast(ref, to: AXValue.self)
        var point = CGPoint.zero
        guard AXValueGetValue(axValue, .cgPoint, &point) else { return nil }
        return point
    }

    private func sizeAttribute(_ attribute: CFString, on element: AXUIElement) -> CGSize? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, attribute, &value) == .success,
              let ref = value,
              CFGetTypeID(ref) == AXValueGetTypeID() else {
            return nil
        }
        let axValue = unsafeDowncast(ref, to: AXValue.self)
        var size = CGSize.zero
        guard AXValueGetValue(axValue, .cgSize, &size) else { return nil }
        return size
    }

    private func setPosition(_ point: CGPoint, on element: AXUIElement) {
        var mutablePoint = point
        if let value = AXValueCreate(.cgPoint, &mutablePoint) {
            AXUIElementSetAttributeValue(element, kAXPositionAttribute as CFString, value)
        }
    }

    private func setSize(_ size: CGSize, on element: AXUIElement) {
        var mutableSize = size
        if let value = AXValueCreate(.cgSize, &mutableSize) {
            AXUIElementSetAttributeValue(element, kAXSizeAttribute as CFString, value)
        }
    }
}

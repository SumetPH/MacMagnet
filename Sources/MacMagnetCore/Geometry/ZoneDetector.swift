import CoreGraphics
import Foundation

public enum ZoneDetector {
    /// Detects the active snap zone for a pointer in AppKit coordinates (bottom-left origin, Y-up).
    ///
    /// - Parameters:
    ///   - point: Pointer position in AppKit global coordinates.
    ///   - visibleFrame: Usable screen area (excluding Menu Bar and Dock) in AppKit coordinates.
    ///   - screenFrame: Full screen bounds in AppKit coordinates (defaults to `visibleFrame`).
    ///   - settings: Current application settings (edge threshold, corner size %, enabled flags).
    /// - Returns: The matching enabled `SnapZone`, or `nil` if outside trigger zones or if the matched zone is disabled.
    public static func detectZone(
        at point: CGPoint,
        in visibleFrame: CGRect,
        screenFrame: CGRect? = nil,
        settings: AppSettings
    ) -> SnapZone? {
        let clampedSettings = settings.clamped()
        guard clampedSettings.isSnappingEnabled else { return nil }

        let containmentFrame = screenFrame ?? visibleFrame
        guard containmentFrame.width > 0, containmentFrame.height > 0 else { return nil }
        // Allow inclusive bounds on maxX/maxY since pointer can reach the exact screen edge.
        guard point.x >= containmentFrame.minX,
              point.x <= containmentFrame.maxX,
              point.y >= containmentFrame.minY,
              point.y <= containmentFrame.maxY else {
            return nil
        }

        let edgePx = CGFloat(clampedSettings.edgeThresholdPx)
        let cornerRatio = CGFloat(clampedSettings.cornerSizePercent / 100.0)
        let cornerWidth = visibleFrame.width * cornerRatio
        let cornerHeight = visibleFrame.height * cornerRatio

        let nearLeft = point.x <= visibleFrame.minX + edgePx
        let nearRight = point.x >= visibleFrame.maxX - edgePx
        let nearTop = point.y >= visibleFrame.maxY - edgePx
        let nearBottom = point.y <= visibleFrame.minY + edgePx

        let inLeftCornerBand = point.x <= visibleFrame.minX + cornerWidth
        let inRightCornerBand = point.x >= visibleFrame.maxX - cornerWidth
        let inTopCornerBand = point.y >= visibleFrame.maxY - cornerHeight
        let inBottomCornerBand = point.y <= visibleFrame.minY + cornerHeight

        let candidate: SnapZone?

        // Prioritize corners over edges where they overlap.
        if (nearTop && inLeftCornerBand) || (nearLeft && inTopCornerBand) {
            candidate = .topLeft
        } else if (nearTop && inRightCornerBand) || (nearRight && inTopCornerBand) {
            candidate = .topRight
        } else if (nearBottom && inLeftCornerBand) || (nearLeft && inBottomCornerBand) {
            candidate = .bottomLeft
        } else if (nearBottom && inRightCornerBand) || (nearRight && inBottomCornerBand) {
            candidate = .bottomRight
        } else if nearLeft {
            candidate = .left
        } else if nearRight {
            candidate = .right
        } else if nearTop {
            candidate = .top
        } else if nearBottom {
            candidate = .bottom
        } else {
            candidate = nil
        }

        guard let zone = candidate, clampedSettings.rule(for: zone).enabled else {
            return nil
        }

        return zone
    }
}

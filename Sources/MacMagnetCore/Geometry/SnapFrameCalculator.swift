import CoreGraphics
import Foundation

public enum SnapFrameCalculator {
    public static let minimumWindowDimension: CGFloat = 100

    /// Computes the target window rectangle in AppKit coordinates (bottom-left origin, Y-up)
    /// relative to the display's `visibleFrame`.
    public static func targetFrame(for rule: ZoneRule, in visibleFrame: CGRect) -> CGRect {
        guard visibleFrame.width > 0, visibleFrame.height > 0 else {
            return .zero
        }

        let clampedRule = rule.clamped()

        let minW = min(minimumWindowDimension, visibleFrame.width)
        let minH = min(minimumWindowDimension, visibleFrame.height)

        let rawWidth = CGFloat(clampedRule.width.resolved(relativeTo: Double(visibleFrame.width)))
        let rawHeight = CGFloat(clampedRule.height.resolved(relativeTo: Double(visibleFrame.height)))

        let width = min(max(rawWidth, minW), visibleFrame.width)
        let height = min(max(rawHeight, minH), visibleFrame.height)

        let offsetX = CGFloat(clampedRule.offsetX.resolved(relativeTo: Double(visibleFrame.width)))
        let offsetY = CGFloat(clampedRule.offsetY.resolved(relativeTo: Double(visibleFrame.height)))

        let rawX: CGFloat
        switch clampedRule.anchor.horizontal {
        case .left:
            rawX = visibleFrame.minX + offsetX
        case .center:
            rawX = visibleFrame.midX - (width / 2.0) + offsetX
        case .right:
            rawX = visibleFrame.maxX - width - offsetX
        }

        let rawY: CGFloat
        switch clampedRule.anchor.vertical {
        case .bottom:
            rawY = visibleFrame.minY + offsetY
        case .center:
            rawY = visibleFrame.midY - (height / 2.0) + offsetY
        case .top:
            rawY = visibleFrame.maxY - height - offsetY
        }

        let clampedX = min(max(rawX, visibleFrame.minX), visibleFrame.maxX - width)
        let clampedY = min(max(rawY, visibleFrame.minY), visibleFrame.maxY - height)

        return CGRect(
            x: clampedX.rounded(),
            y: clampedY.rounded(),
            width: width.rounded(),
            height: height.rounded()
        )
    }

    /// Shifts a rectangle inward so that it fits within `bounds` when possible.
    /// Works identically in both AppKit and Accessibility coordinate spaces.
    public static func clampOrigin(_ rect: CGRect, within bounds: CGRect) -> CGRect {
        var adjusted = rect

        if adjusted.width >= bounds.width {
            adjusted.origin.x = bounds.minX
        } else {
            adjusted.origin.x = min(max(adjusted.origin.x, bounds.minX), bounds.maxX - adjusted.width)
        }

        if adjusted.height >= bounds.height {
            adjusted.origin.y = bounds.minY
        } else {
            adjusted.origin.y = min(max(adjusted.origin.y, bounds.minY), bounds.maxY - adjusted.height)
        }

        return adjusted
    }
}

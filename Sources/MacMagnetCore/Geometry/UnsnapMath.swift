import CoreGraphics
import Foundation

public enum UnsnapMath {
    /// Computes the restored top-left origin in Accessibility coordinates (top-left origin, Y-down)
    /// so that the dragged window's titlebar remains anchored horizontally beneath the pointer.
    public static func restoredOriginAX(
        cursorAX: CGPoint,
        currentFrameAX: CGRect,
        originalSize: CGSize
    ) -> CGPoint {
        let ratioX: CGFloat
        if currentFrameAX.width > 0 {
            let rawRatio = (cursorAX.x - currentFrameAX.minX) / currentFrameAX.width
            ratioX = min(max(rawRatio, 0), 1)
        } else {
            ratioX = 0.5
        }

        let newX = cursorAX.x - ratioX * originalSize.width
        let newY = currentFrameAX.minY
        return CGPoint(x: newX.rounded(), y: newY.rounded())
    }

    /// Returns `true` if two sizes match within the given point tolerance.
    public static func sizesMatch(_ lhs: CGSize, _ rhs: CGSize, tolerance: CGFloat = 12) -> Bool {
        abs(lhs.width - rhs.width) <= tolerance && abs(lhs.height - rhs.height) <= tolerance
    }
}

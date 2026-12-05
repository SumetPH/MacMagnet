import CoreGraphics
import Foundation

public enum CoordinateConverter {
    /// Converts a rectangle from AppKit global coordinates (primary screen bottom-left origin, Y-up)
    /// to Accessibility / CoreGraphics global coordinates (primary screen top-left origin, Y-down).
    public static func appKitToAccessibility(rect: CGRect, primaryScreenMaxY: CGFloat) -> CGRect {
        CGRect(
            x: rect.origin.x,
            y: primaryScreenMaxY - rect.maxY,
            width: rect.width,
            height: rect.height
        )
    }

    /// Converts a rectangle from Accessibility / CoreGraphics global coordinates (top-left origin, Y-down)
    /// to AppKit global coordinates (bottom-left origin, Y-up).
    public static func accessibilityToAppKit(rect: CGRect, primaryScreenMaxY: CGFloat) -> CGRect {
        CGRect(
            x: rect.origin.x,
            y: primaryScreenMaxY - rect.maxY,
            width: rect.width,
            height: rect.height
        )
    }

    /// Converts a point from AppKit global coordinates to Accessibility / CoreGraphics global coordinates.
    public static func appKitToAccessibility(point: CGPoint, primaryScreenMaxY: CGFloat) -> CGPoint {
        CGPoint(x: point.x, y: primaryScreenMaxY - point.y)
    }

    /// Converts a point from Accessibility / CoreGraphics global coordinates to AppKit global coordinates.
    public static func accessibilityToAppKit(point: CGPoint, primaryScreenMaxY: CGFloat) -> CGPoint {
        CGPoint(x: point.x, y: primaryScreenMaxY - point.y)
    }
}

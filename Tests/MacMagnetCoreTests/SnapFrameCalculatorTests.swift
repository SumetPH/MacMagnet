import CoreGraphics
import XCTest
@testable import MacMagnetCore

final class SnapFrameCalculatorTests: XCTestCase {
    private let visibleFrame = CGRect(x: 0, y: 40, width: 1600, height: 960)

    func testAllNineAnchorsWithoutOffsets() {
        let expectations: [(SnapAnchor, CGPoint)] = [
            (.topLeft, CGPoint(x: 0, y: 760)),
            (.topCenter, CGPoint(x: 600, y: 760)),
            (.topRight, CGPoint(x: 1200, y: 760)),
            (.centerLeft, CGPoint(x: 0, y: 400)),
            (.center, CGPoint(x: 600, y: 400)),
            (.centerRight, CGPoint(x: 1200, y: 400)),
            (.bottomLeft, CGPoint(x: 0, y: 40)),
            (.bottomCenter, CGPoint(x: 600, y: 40)),
            (.bottomRight, CGPoint(x: 1200, y: 40))
        ]

        for (anchor, expectedOrigin) in expectations {
            let rule = ZoneRule(
                anchor: anchor,
                width: .pixels(400),
                height: .pixels(240)
            )
            let rect = SnapFrameCalculator.targetFrame(for: rule, in: visibleFrame)
            XCTAssertEqual(rect.origin, expectedOrigin, "Anchor \(anchor) origin mismatch")
            XCTAssertEqual(rect.size, CGSize(width: 400, height: 240))
        }
    }

    func testPercentageSizeWithPixelInwardOffsets() {
        // Spec scenario: anchor bottomLeft, width 50%, height 80%, offsetX 16px, offsetY 24px
        let rule = ZoneRule(
            anchor: .bottomLeft,
            width: .percent(50),
            height: .percent(80),
            offsetX: .pixels(16),
            offsetY: .pixels(24)
        )
        let rect = SnapFrameCalculator.targetFrame(for: rule, in: visibleFrame)
        XCTAssertEqual(rect, CGRect(x: 16, y: 64, width: 800, height: 768))
    }

    func testTopRightInwardOffsets() {
        let rule = ZoneRule(
            anchor: .topRight,
            width: .pixels(500),
            height: .pixels(400),
            offsetX: .pixels(20),
            offsetY: .pixels(30)
        )
        let rect = SnapFrameCalculator.targetFrame(for: rule, in: visibleFrame)
        XCTAssertEqual(rect, CGRect(x: 1080, y: 570, width: 500, height: 400))
    }

    func testFixedPixelSizingClampedToVisibleFrame() {
        let rule = ZoneRule(
            anchor: .topLeft,
            width: .pixels(3000),
            height: .pixels(2000),
            offsetX: .pixels(500),
            offsetY: .pixels(500)
        )
        let rect = SnapFrameCalculator.targetFrame(for: rule, in: visibleFrame)
        XCTAssertEqual(rect, visibleFrame)
    }

    func testClampOriginShiftsOverflowingWindowInward() {
        let bounds = CGRect(x: 0, y: 25, width: 1440, height: 875)
        // App enforced min width 700 instead of 500, spilling 200px off right edge
        let overflowing = CGRect(x: 940, y: 25, width: 700, height: 600)
        let clamped = SnapFrameCalculator.clampOrigin(overflowing, within: bounds)
        XCTAssertEqual(clamped, CGRect(x: 740, y: 25, width: 700, height: 600))
    }
}

import CoreGraphics
import XCTest
@testable import MacMagnetCore

final class ZoneDetectorAndUnsnapTests: XCTestCase {
    private let screenFrame = CGRect(x: 0, y: 0, width: 1000, height: 1000)
    private let visibleFrame = CGRect(x: 0, y: 50, width: 1000, height: 920) // maxY = 970

    func testEdgeDetectionOutsideCorners() {
        let settings = AppSettings.default // edge = 8px, corner = 15% (150x138)

        XCTAssertEqual(
            ZoneDetector.detectZone(at: CGPoint(x: 4, y: 500), in: visibleFrame, screenFrame: screenFrame, settings: settings),
            .left
        )
        XCTAssertEqual(
            ZoneDetector.detectZone(at: CGPoint(x: 996, y: 500), in: visibleFrame, screenFrame: screenFrame, settings: settings),
            .right
        )
        XCTAssertEqual(
            ZoneDetector.detectZone(at: CGPoint(x: 500, y: 968), in: visibleFrame, screenFrame: screenFrame, settings: settings),
            .top
        )
        // Pointer pushed into menu bar above visibleFrame.maxY still triggers top edge
        XCTAssertEqual(
            ZoneDetector.detectZone(at: CGPoint(x: 500, y: 995), in: visibleFrame, screenFrame: screenFrame, settings: settings),
            .top
        )
        XCTAssertEqual(
            ZoneDetector.detectZone(at: CGPoint(x: 500, y: 52), in: visibleFrame, screenFrame: screenFrame, settings: settings),
            .bottom
        )
        // Center produces nil
        XCTAssertNil(
            ZoneDetector.detectZone(at: CGPoint(x: 500, y: 500), in: visibleFrame, screenFrame: screenFrame, settings: settings)
        )
    }

    func testCornerPriorityOverEdges() {
        let settings = AppSettings.default

        XCTAssertEqual(
            ZoneDetector.detectZone(at: CGPoint(x: 3, y: 965), in: visibleFrame, screenFrame: screenFrame, settings: settings),
            .topLeft
        )
        XCTAssertEqual(
            ZoneDetector.detectZone(at: CGPoint(x: 997, y: 965), in: visibleFrame, screenFrame: screenFrame, settings: settings),
            .topRight
        )
        XCTAssertEqual(
            ZoneDetector.detectZone(at: CGPoint(x: 3, y: 55), in: visibleFrame, screenFrame: screenFrame, settings: settings),
            .bottomLeft
        )
        XCTAssertEqual(
            ZoneDetector.detectZone(at: CGPoint(x: 997, y: 55), in: visibleFrame, screenFrame: screenFrame, settings: settings),
            .bottomRight
        )
    }

    func testDisabledZoneReturnsNil() {
        var settings = AppSettings.default
        var topLeftRule = settings.rule(for: .topLeft)
        topLeftRule.enabled = false
        settings.setRule(topLeftRule, for: .topLeft)

        // Even though pointer is at top-left overlap, disabled corner returns nil
        XCTAssertNil(
            ZoneDetector.detectZone(at: CGPoint(x: 2, y: 968), in: visibleFrame, screenFrame: screenFrame, settings: settings)
        )
    }

    func testGlobalDisableReturnsNil() {
        var settings = AppSettings.default
        settings.isSnappingEnabled = false

        XCTAssertNil(
            ZoneDetector.detectZone(at: CGPoint(x: 2, y: 500), in: visibleFrame, screenFrame: screenFrame, settings: settings)
        )
    }

    func testUnsnapMathPreservesPointerHorizontalRatio() {
        // Snapped window spans x: 0..1000, cursor at x: 750 (ratio = 0.75)
        // Original width = 400 -> newX = 750 - 0.75 * 400 = 450
        let currentFrameAX = CGRect(x: 0, y: 25, width: 1000, height: 800)
        let cursorAX = CGPoint(x: 750, y: 40)
        let originalSize = CGSize(width: 400, height: 500)

        let restoredOrigin = UnsnapMath.restoredOriginAX(
            cursorAX: cursorAX,
            currentFrameAX: currentFrameAX,
            originalSize: originalSize
        )

        XCTAssertEqual(restoredOrigin, CGPoint(x: 450, y: 25))
    }

    func testSizesMatchWithinTolerance() {
        XCTAssertTrue(UnsnapMath.sizesMatch(CGSize(width: 800, height: 600), CGSize(width: 805, height: 595)))
        XCTAssertFalse(UnsnapMath.sizesMatch(CGSize(width: 800, height: 600), CGSize(width: 850, height: 600)))
    }
}

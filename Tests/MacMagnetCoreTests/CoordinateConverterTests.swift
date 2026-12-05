import CoreGraphics
import XCTest
@testable import MacMagnetCore

final class CoordinateConverterTests: XCTestCase {
    func testPrimaryMonitorConversion() {
        // Primary screen 1440x900, visibleFrame excludes 25px menu bar at top and 50px dock at bottom
        let primaryMaxY: CGFloat = 900
        let appKitRect = CGRect(x: 0, y: 50, width: 720, height: 825) // maxY = 875
        let axRect = CoordinateConverter.appKitToAccessibility(rect: appKitRect, primaryScreenMaxY: primaryMaxY)

        XCTAssertEqual(axRect, CGRect(x: 0, y: 25, width: 720, height: 825))
        XCTAssertEqual(
            CoordinateConverter.accessibilityToAppKit(rect: axRect, primaryScreenMaxY: primaryMaxY),
            appKitRect
        )
    }

    func testSecondaryMonitorStaggeredAbovePrimary() {
        // Primary: (0, 0, 1440, 900), Secondary above primary: (0, 900, 1920, 1080)
        // Top-left of secondary in AppKit: y = 1980 - 500 = 1480, height = 500 (maxY = 1980)
        // In AX coordinates: y = 900 - 1980 = -1080
        let primaryMaxY: CGFloat = 900
        let secondaryTopLeft = CGRect(x: 0, y: 1480, width: 960, height: 500)
        let axRect = CoordinateConverter.appKitToAccessibility(rect: secondaryTopLeft, primaryScreenMaxY: primaryMaxY)

        XCTAssertEqual(axRect, CGRect(x: 0, y: -1080, width: 960, height: 500))
        XCTAssertEqual(
            CoordinateConverter.accessibilityToAppKit(rect: axRect, primaryScreenMaxY: primaryMaxY),
            secondaryTopLeft
        )
    }

    func testSecondaryMonitorStaggeredRightAndLower() {
        // Primary: (0, 0, 1440, 900), Secondary to the right & lower: (1440, -200, 1920, 1080)
        // Visible rect on secondary: x = 1440, y = -200, w = 960, h = 1055 (maxY = 855)
        let primaryMaxY: CGFloat = 900
        let secondaryRect = CGRect(x: 1440, y: -200, width: 960, height: 1055)
        let axRect = CoordinateConverter.appKitToAccessibility(rect: secondaryRect, primaryScreenMaxY: primaryMaxY)

        XCTAssertEqual(axRect, CGRect(x: 1440, y: 45, width: 960, height: 1055))
        XCTAssertEqual(
            CoordinateConverter.accessibilityToAppKit(rect: axRect, primaryScreenMaxY: primaryMaxY),
            secondaryRect
        )
    }

    func testPointRoundTrip() {
        let primaryMaxY: CGFloat = 1080
        let pt = CGPoint(x: 320, y: 740)
        let ax = CoordinateConverter.appKitToAccessibility(point: pt, primaryScreenMaxY: primaryMaxY)
        XCTAssertEqual(ax, CGPoint(x: 320, y: 340))
        XCTAssertEqual(CoordinateConverter.accessibilityToAppKit(point: ax, primaryScreenMaxY: primaryMaxY), pt)
    }
}

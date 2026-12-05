import XCTest
@testable import MacMagnetCore

final class ModelsTests: XCTestCase {
    func testDefaultPresetsMatchSpecification() {
        let settings = AppSettings.default
        XCTAssertEqual(settings.schemaVersion, AppSettings.currentSchemaVersion)
        XCTAssertTrue(settings.isSnappingEnabled)
        XCTAssertTrue(settings.showMenuBarIcon)
        XCTAssertTrue(settings.showPreviewOverlay)
        XCTAssertTrue(settings.restoreSizeOnUnsnap)
        XCTAssertEqual(settings.edgeThresholdPx, 8)
        XCTAssertEqual(settings.cornerSizePercent, 15)
        XCTAssertEqual(settings.zoneRules.count, 8)

        let left = settings.rule(for: .left)
        XCTAssertEqual(left.anchor, .topLeft)
        XCTAssertEqual(left.width, .percent(50))
        XCTAssertEqual(left.height, .percent(100))
        XCTAssertEqual(left.offsetX, .pixels(0))
        XCTAssertEqual(left.offsetY, .pixels(0))

        let right = settings.rule(for: .right)
        XCTAssertEqual(right.anchor, .topRight)
        XCTAssertEqual(right.width, .percent(50))
        XCTAssertEqual(right.height, .percent(100))

        let top = settings.rule(for: .top)
        XCTAssertEqual(top.anchor, .topLeft)
        XCTAssertEqual(top.width, .percent(100))
        XCTAssertEqual(top.height, .percent(100))

        let bottom = settings.rule(for: .bottom)
        XCTAssertEqual(bottom.anchor, .bottomLeft)
        XCTAssertEqual(bottom.width, .percent(100))
        XCTAssertEqual(bottom.height, .percent(50))

        for (zone, expectedAnchor): (SnapZone, SnapAnchor) in [
            (.topLeft, .topLeft),
            (.topRight, .topRight),
            (.bottomLeft, .bottomLeft),
            (.bottomRight, .bottomRight)
        ] {
            let rule = settings.rule(for: zone)
            XCTAssertEqual(rule.anchor, expectedAnchor)
            XCTAssertEqual(rule.width, .percent(50))
            XCTAssertEqual(rule.height, .percent(50))
            XCTAssertEqual(rule.offsetX, .pixels(0))
            XCTAssertEqual(rule.offsetY, .pixels(0))
            XCTAssertTrue(rule.enabled)
        }
    }

    func testClampingBoundsAndNonFiniteValues() {
        var settings = AppSettings.default
        settings.edgeThresholdPx = -50
        settings.cornerSizePercent = 999
        settings.zoneRules[.left] = ZoneRule(
            enabled: true,
            anchor: .center,
            width: .percent(250),
            height: .pixels(10),
            offsetX: .percent(.nan),
            offsetY: .pixels(50000)
        )

        let clamped = settings.clamped()
        XCTAssertEqual(clamped.edgeThresholdPx, AppSettings.minEdgeThresholdPx)
        XCTAssertEqual(clamped.cornerSizePercent, AppSettings.maxCornerSizePercent)

        let left = clamped.rule(for: .left)
        XCTAssertEqual(left.width, .percent(100))
        XCTAssertEqual(left.height, .pixels(100))
        XCTAssertEqual(left.offsetX, .percent(0))
        XCTAssertEqual(left.offsetY, .pixels(DimensionValue.maxPixelOffset))
    }
}

import Foundation
import XCTest
@testable import MacMagnetCore

@MainActor
final class SettingsStoreTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!

    override func setUp() async throws {
        try await super.setUp()
        suiteName = "com.macmagnet.tests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
    }

    override func tearDown() async throws {
        defaults.removePersistentDomain(forName: suiteName)
        defaults = nil
        suiteName = nil
        try await super.tearDown()
    }

    func testRoundTripPersistence() {
        let store = SettingsStore(userDefaults: defaults)
        store.update { settings in
            settings.edgeThresholdPx = 16
            settings.cornerSizePercent = 25
            settings.showPreviewOverlay = false
            settings.setRule(
                ZoneRule(
                    enabled: true,
                    anchor: .center,
                    width: .pixels(900),
                    height: .percent(80),
                    offsetX: .pixels(10),
                    offsetY: .pixels(-20)
                ),
                for: .left
            )
        }

        let reloaded = SettingsStore(userDefaults: defaults)
        XCTAssertEqual(reloaded.settings.edgeThresholdPx, 16)
        XCTAssertEqual(reloaded.settings.cornerSizePercent, 25)
        XCTAssertFalse(reloaded.settings.showPreviewOverlay)
        XCTAssertEqual(reloaded.settings.rule(for: .left).anchor, .center)
        XCTAssertEqual(reloaded.settings.rule(for: .left).width, .pixels(900))
    }

    func testCorruptedDataFallsBackToDefaults() {
        defaults.set(Data("not valid json {{{".utf8), forKey: SettingsStore.defaultStorageKey)

        let store = SettingsStore(userDefaults: defaults)
        XCTAssertEqual(store.settings, AppSettings.default)
    }

    func testResetZoneAndResetAll() {
        let store = SettingsStore(userDefaults: defaults)
        store.update { settings in
            settings.setRule(
                ZoneRule(enabled: false, anchor: .center, width: .pixels(500), height: .pixels(500)),
                for: .left
            )
            settings.setRule(
                ZoneRule(enabled: false, anchor: .center, width: .pixels(500), height: .pixels(500)),
                for: .right
            )
        }

        store.resetZone(.left)
        XCTAssertEqual(store.settings.rule(for: .left), ZoneRule.defaultRule(for: .left))
        XCTAssertFalse(store.settings.rule(for: .right).enabled)

        store.resetAllZones()
        XCTAssertEqual(store.settings.rule(for: .right), ZoneRule.defaultRule(for: .right))
    }
}

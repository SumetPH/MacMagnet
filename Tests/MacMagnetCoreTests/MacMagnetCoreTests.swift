import XCTest
@testable import MacMagnetCore

final class MacMagnetCoreTests: XCTestCase {
    func testVersionExists() {
        XCTAssertFalse(MacMagnetCoreVersion.current.isEmpty)
    }
}

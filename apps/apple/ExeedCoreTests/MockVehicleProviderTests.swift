import XCTest
@testable import ExeedCore

final class MockVehicleProviderTests: XCTestCase {
    private let fixedNow = ISO8601DateFormatter().date(from: "2026-12-16T05:00:00Z")!

    func testDemoStatusMatchesSharedContract() throws {
        let fixedNow = self.fixedNow
        let provider = MockVehicleProvider(now: { fixedNow })
        let status = try provider.getStatus(vehicleId: DemoData.vehicleId)

        XCTAssertEqual(status.battery.soc, 68)
        XCTAssertEqual(status.battery.rangeTotalKm, 1180)
        XCTAssertEqual(status.battery.fuelPct, 43)
        XCTAssertEqual(status.doors.locked, true)
        XCTAssertEqual(status.charging.plugged, true)
        XCTAssertEqual(status.charging.charging, false)
        XCTAssertTrue(status.readOnly)
        XCTAssertTrue(status.sample)
        XCTAssertEqual(status.capabilities, ["status.read", "location.read"])
    }

    func testTimestampsDeriveFromInjectedClock() throws {
        let fixedNow = self.fixedNow
        let provider = MockVehicleProvider(now: { fixedNow })
        let status = try provider.getStatus(vehicleId: DemoData.vehicleId)

        XCTAssertEqual(status.lastSeenAt, "2026-12-16T04:57:00Z")
        XCTAssertEqual(status.updatedAt, "2026-12-16T04:59:40Z")
        XCTAssertEqual(status.location.updatedAt, status.lastSeenAt)
    }

    func testUnknownVehicleIsRejected() {
        let fixedNow = self.fixedNow
        let provider = MockVehicleProvider(now: { fixedNow })

        XCTAssertThrowsError(try provider.getStatus(vehicleId: "missing-vehicle")) { error in
            XCTAssertEqual(error as? VehicleProviderError, .vehicleNotFound)
        }
    }
}

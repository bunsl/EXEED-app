import XCTest
@testable import ExeedCore

final class CloudMapperTests: XCTestCase {
    private var responses: [String: Any] = [:]
    private let updatedAt = ISO8601DateFormatter().date(from: "2026-12-16T05:00:00Z")!
    private let zone = TimeZone(identifier: "Asia/Shanghai")!

    override func setUpWithError() throws {
        responses = try loadProtocolJSON("fixtures/cloud-responses.json")
    }

    func testMapsOnlyConfirmedFields() throws {
        let raw = try rawStatus()
        let status = CloudMapper.toStatus(
            CloudSnapshot(raw: raw),
            vehicleId: "vin-test",
            updatedAt: updatedAt,
            rawTimeZone: zone
        )

        XCTAssertEqual(status.provider, "cloud")
        XCTAssertFalse(status.sample)
        XCTAssertTrue(status.readOnly)
        XCTAssertEqual(status.online, true)
        XCTAssertEqual(status.lastSeenAt, "2026-12-06T14:23:38Z")
        XCTAssertEqual(status.updatedAt, "2026-12-16T05:00:00Z")

        XCTAssertEqual(status.battery.soc, 71)
        XCTAssertEqual(status.battery.rangeEvKm, 135)
        XCTAssertEqual(status.battery.rangeTotalKm, 772)
        XCTAssertEqual(status.battery.fuelPct, 53)
        XCTAssertNil(status.battery.sohPct)
        XCTAssertNil(status.battery.cycles)
        XCTAssertNil(status.battery.auxVoltage12v)

        XCTAssertEqual(status.doors.locked, true)
        XCTAssertEqual(status.doors.frontLeft, "closed")
        XCTAssertEqual(status.doors.rearLeft, "closed")
        XCTAssertEqual(status.doors.trunk, "closed")
        XCTAssertNil(status.doors.childLock)
        XCTAssertNil(status.windows.frontLeft)
        XCTAssertNil(status.sunroof.openPct)

        XCTAssertEqual(status.climate.on, true)
        XCTAssertEqual(status.climate.targetTempC ?? -1, 22.0, accuracy: 0.001)
        XCTAssertEqual(status.climate.cabinTempC ?? -1, 15.5, accuracy: 0.001)
        XCTAssertNil(status.climate.outsideTempC)
        XCTAssertEqual(status.climate.seatHeatDriver, 1)
        XCTAssertEqual(status.climate.seatVentDriver, 0)
        XCTAssertEqual(status.climate.seatHeatPassenger, 0)
        XCTAssertEqual(status.climate.wheelHeat, true)
        XCTAssertNil(status.climate.fanLevel)

        XCTAssertEqual(status.tires.unit, "kpa")
        XCTAssertEqual(status.tires.fl ?? -1, 235.0, accuracy: 0.001)
        XCTAssertEqual(status.tires.fr ?? -1, 232.0, accuracy: 0.001)
        XCTAssertEqual(status.tires.rl ?? -1, 235.0, accuracy: 0.001)
        XCTAssertEqual(status.tires.rr ?? -1, 229.0, accuracy: 0.001)
        XCTAssertEqual(status.tires.warning, false)

        XCTAssertNil(status.charging.plugged)
        XCTAssertNil(status.charging.charging)
        XCTAssertNil(status.charging.powerKw)
        XCTAssertEqual(status.charging.remainMinutes, 0)

        XCTAssertEqual(status.location.lat ?? -1, 12.3456, accuracy: 0.0001)
        XCTAssertEqual(status.location.lng ?? -1, 78.9012, accuracy: 0.0001)
        XCTAssertNil(status.location.address)
        XCTAssertEqual(status.location.updatedAt, status.lastSeenAt)
        XCTAssertNil(status.security.sentryOn)
        XCTAssertEqual(status.capabilities, ["status.read", "location.read"])
    }

    func testReportsTireWarningFromConfirmedFlags() throws {
        var raw = try rawStatus()
        raw["lFrontTyreCall"] = "1"

        let status = CloudMapper.toStatus(
            CloudSnapshot(raw: raw),
            vehicleId: "vin-test",
            updatedAt: updatedAt,
            rawTimeZone: zone
        )

        XCTAssertEqual(status.tires.warning, true)
        XCTAssertEqual(status.tires.warningWheel, "FL")
    }

    func testLeavesInvalidOrMissingValuesEmpty() {
        let raw: [String: Any] = [
            "online": "9",
            "lat": "0",
            "lon": "0",
            "doorLock": "2",
            "leftFrontTyrekPa": "0",
            "systemDatetime": "bad",
        ]
        let status = CloudMapper.toStatus(
            CloudSnapshot(raw: raw),
            vehicleId: "vin-test",
            updatedAt: updatedAt,
            rawTimeZone: zone
        )

        XCTAssertNil(status.online)
        XCTAssertNil(status.lastSeenAt)
        XCTAssertNil(status.doors.locked)
        XCTAssertNil(status.tires.fl)
        XCTAssertNil(status.location.lat)
        XCTAssertNil(status.location.updatedAt)
        XCTAssertEqual(status.capabilities, ["status.read"])
    }

    func testVehicleSummaryDoesNotExposeFullVin() {
        let vin = "LSAMPLE0000000001"
        let record = CloudVehicleRecord(vin: vin, raw: ["modelName": "Synthetic Model"])

        let summary = CloudMapper.toVehicleSummary(record)

        XCTAssertEqual(summary.vinSuffix, "000001")
        XCTAssertEqual(summary.brand, "EXEED")
        XCTAssertTrue(summary.id.hasPrefix("vin-"))
        XCTAssertFalse(summary.id.contains(vin))
        XCTAssertEqual(summary.id, CloudMapper.toVehicleSummary(record).id)
        XCTAssertNil(summary.series)
        XCTAssertNil(summary.online)
    }

    private func rawStatus() throws -> [String: Any] {
        let fixture = try XCTUnwrap(responses["tspStatus"] as? [String: Any])
        let data = try XCTUnwrap(fixture["data"] as? String)
        return try XCTUnwrap(
            JSONSerialization.jsonObject(with: Data(data.utf8)) as? [String: Any]
        )
    }

    private func loadProtocolJSON(_ relativePath: String) throws -> [String: Any] {
        let repoRoot = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
        let url = repoRoot
            .appendingPathComponent("protocol")
            .appendingPathComponent(relativePath)
        let data = try Data(contentsOf: url)
        return try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
    }
}

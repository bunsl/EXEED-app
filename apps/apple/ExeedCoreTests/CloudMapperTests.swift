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

    func testMapsConfirmedExtendedFieldsWithoutExposingFullVin() throws {
        let json = """
        {
          "time":"2026-12-06 22:23:38",
          "vin":"LSAMPLE0000000001",
          "odometer":"28540",
          "gearState":"13",
          "speedCar":"42",
          "hVoltageState":"1",
          "electricityCall":"0",
          "chargingCoverState":"1",
          "acCurrent":"16",
          "acVoltage":"220",
          "averageElectricity":"16.8",
          "averageFuel":"6.4",
          "afterChargingMileage":"186",
          "afterChargingAverageEnergy":"15.9",
          "afterChargingAverageSpeed":"38",
          "afterAddOilMileage":"642",
          "afterAddOilAverageEnergy":"6.8",
          "afterAddOilAverageSpeed":"55",
          "afterEnergyLowVoltageRate":"8",
          "afterEnergyOtherRate":"5",
          "afterEnergyThermalRate":"18",
          "afterEnergyTravelRate":"69",
          "lFrontTyre":"2.4",
          "rFrontTyre":"2.4",
          "lRearTyre":"2.4",
          "rRearTyre":"2.3",
          "lFrontTyreTemp":"31",
          "rFrontTyreTemp":"32",
          "lRearTyreTemp":"30",
          "rRearTyreTemp":"31",
          "lSeatHeatingState2":"0",
          "lSeatVentilateState2":"1",
          "mSeatHeatingState2":"2",
          "mSeatVentilateState2":"3",
          "rSeatHeatingState2":"1",
          "rSeatVentilateState2":"0",
          "vcuFuelMileage":"978",
          "vcuElectricitymileageCltc":"210",
          "vcuElectricitymileageWltc":"175",
          "vcuFuelMileageCltc":"1020",
          "vcuFuelMileageWltc":"890"
        }
        """
        let raw = try XCTUnwrap(
            JSONSerialization.jsonObject(with: Data(json.utf8)) as? [String: Any]
        )
        let status = CloudMapper.toStatus(
            CloudSnapshot(raw: raw),
            vehicleId: "vin-test",
            updatedAt: updatedAt,
            rawTimeZone: zone
        )
        let fields = Dictionary(
            uniqueKeysWithValues: status.telemetry.map { ($0.key, $0) }
        )

        XCTAssertEqual(status.telemetry.count, 86)
        XCTAssertEqual(status.telemetry.map { $0.key }.count, Set(status.telemetry.map { $0.key }).count)
        XCTAssertEqual(status.reportedAt, "2026-12-06T14:23:38Z")
        XCTAssertEqual(fields["odometer"]?.value, "28,540")
        XCTAssertEqual(fields["gearState"]?.value, "D")
        XCTAssertEqual(fields["hVoltageState"]?.value, "接通")
        XCTAssertEqual(fields["chargingCoverState"]?.value, "打开")
        XCTAssertEqual(fields["acPower"]?.value, "3.5")
        XCTAssertEqual(fields["vcuFuelMileage"]?.value, "978")
        XCTAssertEqual(status.telemetry.first(where: { $0.group == "range" })?.value, "978")
        XCTAssertEqual(fields["lSeatVentilateState2"]?.value, "一档")
        XCTAssertEqual(fields["mSeatHeatingState2"]?.value, "二档")
        XCTAssertEqual(fields["mSeatVentilateState2"]?.value, "三档")
        XCTAssertNil(fields["vin"])
    }

    func testMapsUnconfirmedFieldsAsRawPendingValues() throws {
        let json = """
        {
          "frontLeftWindowState":"1",
          "chargingFlag":"3",
          "totalVoltage":"398.4",
          "comprehensiveMileage":"1200",
          "carReadyStatus":"2",
          "sentinelMode":"1",
          "vin":"LSAMPLE0000000001"
        }
        """
        let raw = try XCTUnwrap(
            JSONSerialization.jsonObject(with: Data(json.utf8)) as? [String: Any]
        )
        let status = CloudMapper.toStatus(
            CloudSnapshot(raw: raw),
            vehicleId: "vin-test",
            updatedAt: updatedAt,
            rawTimeZone: zone
        )
        let fields = Dictionary(
            uniqueKeysWithValues: status.telemetry.map { ($0.key, $0) }
        )
        let pending = status.telemetry.filter { $0.group.hasPrefix("pending") }

        XCTAssertEqual(status.telemetry.count, 86)
        XCTAssertEqual(pending.count, 46)
        XCTAssertEqual(Set(pending.map { $0.group }).count, 5)
        XCTAssertEqual(fields["frontLeftWindowState"]?.value, "1")
        XCTAssertEqual(fields["chargingFlag"]?.value, "3")
        XCTAssertEqual(fields["totalVoltage"]?.value, "398.4")
        XCTAssertEqual(fields["comprehensiveMileage"]?.value, "1200")
        XCTAssertEqual(fields["carReadyStatus"]?.value, "2")
        XCTAssertEqual(fields["sentinelMode"]?.value, "1")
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

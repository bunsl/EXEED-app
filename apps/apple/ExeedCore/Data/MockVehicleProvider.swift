import Foundation

public struct MockVehicleProvider: VehicleProvider {
    public let name = "mock"

    private let now: @Sendable () -> Date

    public init(now: @escaping @Sendable () -> Date = Date.init) {
        self.now = now
    }

    public func listVehicles() -> [VehicleSummary] {
        [
            VehicleSummary(
                id: DemoData.vehicleId,
                vinSuffix: "T5DEMO",
                brand: "EXEED",
                series: "星途 ET5",
                trim: "增程 Max 四驱",
                modelYear: 2026,
                powerType: "EREV",
                nickname: "演示车辆",
                role: "owner",
                online: true
            ),
        ]
    }

    public func getStatus(vehicleId: String) throws -> VehicleStatus {
        guard vehicleId == DemoData.vehicleId else {
            throw VehicleProviderError.vehicleNotFound
        }

        let lastSeenAt = isoString(now().addingTimeInterval(-180))

        return VehicleStatus(
            vehicleId: DemoData.vehicleId,
            provider: name,
            readOnly: true,
            sample: true,
            online: true,
            lastSeenAt: lastSeenAt,
            updatedAt: isoString(now().addingTimeInterval(-20)),
            battery: BatteryState(
                soc: 68,
                rangeEvKm: 202,
                rangeTotalKm: 1180,
                fuelPct: 43,
                sohPct: 97.2,
                cycles: 214,
                auxVoltage12v: 12.6,
                tempC: 26.0
            ),
            doors: DoorsState(
                locked: true,
                childLock: false,
                frontLeft: "closed",
                frontRight: "closed",
                rearLeft: "closed",
                rearRight: "closed",
                trunk: "closed",
                hood: "closed"
            ),
            windows: WindowsState(
                frontLeft: 0,
                frontRight: 0,
                rearLeft: 0,
                rearRight: 0
            ),
            sunroof: SunroofState(openPct: 0, shadePct: 0),
            climate: ClimateState(
                on: false,
                targetTempC: 24.0,
                fanLevel: 3,
                mode: "face",
                defrost: false,
                recirculation: true,
                seatHeatDriver: 0,
                seatVentDriver: 0,
                seatHeatPassenger: 0,
                seatVentPassenger: 0,
                wheelHeat: false,
                cabinTempC: 29.0,
                outsideTempC: 24.0
            ),
            tires: TiresState(
                unit: "kpa",
                fl: 240.0,
                fr: 240.0,
                rl: 240.0,
                rr: 230.0,
                warning: false,
                warningWheel: nil
            ),
            charging: ChargingState(
                plugged: true,
                charging: false,
                powerKw: 0.0,
                limitPct: 90,
                sessionKwh: 18.4,
                remainMinutes: nil,
                schedule: ChargingSchedule(
                    enabled: false,
                    startTime: "23:30",
                    repeatRule: "daily"
                ),
                batteryPreheat: false
            ),
            location: LocationState(
                lat: 31.0,
                lng: 121.0,
                address: "示例市示例区示例路 1 号",
                parkingSpot: "B2 · A-17",
                updatedAt: lastSeenAt
            ),
            security: SecurityState(
                sentryOn: false,
                sentrySensitivity: 2,
                geofenceEnabled: false,
                geofenceRadiusM: 500,
                alarmActive: false
            ),
            capabilities: ["status.read", "location.read"]
        )
    }

    private func isoString(_ date: Date) -> String {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        return formatter.string(from: date)
    }
}

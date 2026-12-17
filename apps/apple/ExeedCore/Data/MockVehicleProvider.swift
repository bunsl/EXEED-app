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
            capabilities: ["status.read", "location.read"],
            reportedAt: isoString(now().addingTimeInterval(-95)),
            telemetry: demoTelemetry()
        )
    }

    private func demoTelemetry() -> [TelemetryField] {
        [
            demo("vcuFuelMileage", "range", "燃油续航", "978", "km"),
            demo("vcuElectricitymileageCltc", "range", "纯电续航·CLTC", "210", "km"),
            demo("vcuElectricitymileageWltc", "range", "纯电续航·WLTC", "175", "km"),
            demo("vcuFuelMileageCltc", "range", "燃油续航·CLTC", "1,020", "km"),
            demo("vcuFuelMileageWltc", "range", "燃油续航·WLTC", "890", "km"),
            demo("odometer", "drive", "总里程", "28,540", "km"),
            demo("gearState", "drive", "挡位", "P", ""),
            demo("speedCar", "drive", "车速", "0", "km/h"),
            demo("hVoltageState", "drive", "高压系统状态", "接通", ""),
            demo("electricityCall", "drive", "电量提醒标记", "正常", ""),
            demo("chargingCoverState", "chargingInput", "充电口状态", "打开", ""),
            demo("acCurrent", "chargingInput", "交流充电电流", "16", "A"),
            demo("acVoltage", "chargingInput", "交流充电电压", "220", "V"),
            demo("acPower", "chargingInput", "慢充功率", "3.5", "kW"),
            demo("averageElectricity", "efficiency", "平均电耗", "16.8", "kWh/100km"),
            demo("averageFuel", "efficiency", "平均油耗", "6.4", "L/100km"),
            demo("afterChargingMileage", "sinceCharge", "充电后行驶里程", "186", "km"),
            demo("afterChargingAverageEnergy", "sinceCharge", "充电后平均电耗", "15.9", "kWh/100km"),
            demo("afterChargingAverageSpeed", "sinceCharge", "充电后平均车速", "38", "km/h"),
            demo("afterAddOilMileage", "sinceRefuel", "加油后行驶里程", "642", "km"),
            demo("afterAddOilAverageEnergy", "sinceRefuel", "加油后平均能耗", "6.8", "L/100km"),
            demo("afterAddOilAverageSpeed", "sinceRefuel", "加油后平均车速", "55", "km/h"),
            demo("afterEnergyLowVoltageRate", "energyBreakdown", "能量分配·低压", "8", "%"),
            demo("afterEnergyOtherRate", "energyBreakdown", "能量分配·其他", "5", "%"),
            demo("afterEnergyThermalRate", "energyBreakdown", "能量分配·空调", "18", "%"),
            demo("afterEnergyTravelRate", "energyBreakdown", "能量分配·行驶", "69", "%"),
            demo("lFrontTyre", "tireBar", "左前胎压", "2.4", "bar"),
            demo("rFrontTyre", "tireBar", "右前胎压", "2.4", "bar"),
            demo("lRearTyre", "tireBar", "左后胎压", "2.4", "bar"),
            demo("rRearTyre", "tireBar", "右后胎压", "2.3", "bar"),
            demo("lFrontTyreTemp", "tireTemp", "左前胎温", "31", "°C"),
            demo("rFrontTyreTemp", "tireTemp", "右前胎温", "32", "°C"),
            demo("lRearTyreTemp", "tireTemp", "左后胎温", "30", "°C"),
            demo("rRearTyreTemp", "tireTemp", "右后胎温", "31", "°C"),
            demo("lSeatHeatingState2", "rearSeats", "左后座椅加热", "关闭", ""),
            demo("lSeatVentilateState2", "rearSeats", "左后座椅通风", "一档", ""),
            demo("mSeatHeatingState2", "rearSeats", "中排座椅加热", "关闭", ""),
            demo("mSeatVentilateState2", "rearSeats", "中排座椅通风", "二档", ""),
            demo("rSeatHeatingState2", "rearSeats", "右后座椅加热", "一档", ""),
            demo("rSeatVentilateState2", "rearSeats", "右后座椅通风", "关闭", ""),
        ]
    }

    private func demo(
        _ key: String,
        _ group: String,
        _ label: String,
        _ value: String,
        _ unit: String
    ) -> TelemetryField {
        TelemetryField(key: key, group: group, label: label, value: value, unit: unit)
    }

    private func isoString(_ date: Date) -> String {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        return formatter.string(from: date)
    }
}

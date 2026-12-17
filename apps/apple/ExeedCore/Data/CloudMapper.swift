import CryptoKit
import Foundation

/// Maps confirmed raw EXEED fields into the canonical read-only model.
/// Unconfirmed fields remain nil instead of being guessed; the raw snapshot is
/// still available from the protocol layer for diagnostics and future mapping.
public enum CloudMapper {
    public static func vehicleId(forVin vin: String) -> String {
        let digest = SHA256.hash(data: Data(("exeed:" + vin).utf8))
        let suffix = Data(digest).prefix(12).map { String(format: "%02x", $0) }.joined()
        return "vin-\(suffix)"
    }

    public static func toVehicleSummary(_ record: CloudVehicleRecord) -> VehicleSummary {
        let suffix = record.vin.count > 6
            ? String(record.vin.suffix(6))
            : String(record.vin.suffix(2))
        return VehicleSummary(
            id: vehicleId(forVin: record.vin),
            vinSuffix: suffix,
            brand: "EXEED",
            series: nil,
            trim: nil,
            modelYear: nil,
            powerType: nil,
            nickname: nil,
            role: nil,
            online: nil
        )
    }

    public static func toStatus(
        _ snapshot: CloudSnapshot,
        vehicleId: String,
        updatedAt: Date = Date(),
        rawTimeZone: TimeZone = .current
    ) -> VehicleStatus {
        let raw = snapshot.raw
        let lastSeenAt = parseTimestamp(text(raw, "systemDatetime"), timeZone: rawTimeZone)
        let reportedAt = parseTimestamp(text(raw, "time"), timeZone: rawTimeZone)
        let rangeEv = intValue(raw, "vcuElectricitymileage", min: 0, max: 10_000_000)
        let fuelRange = intValue(raw, "vcuFuelMileage", min: 0, max: 10_000_000)
        let rangeTotal: Int?
        if let rangeEv, let fuelRange {
            rangeTotal = rangeEv + fuelRange
        } else {
            rangeTotal = nil
        }
        let online: Bool?
        switch text(raw, "online") ?? "" {
        case "0": online = false
        case "1": online = true
        default: online = nil
        }

        let tireFlags: [(String, Bool?)] = [
            ("FL", flag(raw, "lFrontTyreCall")),
            ("FR", flag(raw, "rFrontTyreCall")),
            ("RL", flag(raw, "lRearTyreCall")),
            ("RR", flag(raw, "rRearTyreCall")),
        ]
        let knownTireFlags = tireFlags.filter { $0.1 != nil }
        let tireWarning: Bool?
        if knownTireFlags.contains(where: { $0.1 == true }) {
            tireWarning = true
        } else if knownTireFlags.isEmpty {
            tireWarning = nil
        } else if knownTireFlags.count == tireFlags.count {
            tireWarning = false
        } else {
            tireWarning = nil
        }

        let latitude = coordinate(raw, "lat", min: -90, max: 90)
        let longitude = coordinate(raw, "lon", min: -180, max: 180)
        let hasLocation = latitude != nil && longitude != nil && !(latitude == 0 && longitude == 0)

        var capabilities = ["status.read"]
        if hasLocation {
            capabilities.append("location.read")
        }

        return VehicleStatus(
            vehicleId: vehicleId,
            provider: "cloud",
            readOnly: true,
            sample: false,
            online: online,
            lastSeenAt: lastSeenAt,
            updatedAt: isoString(updatedAt),
            battery: BatteryState(
                soc: intValue(raw, "electricitySurplus", min: 0, max: 100),
                rangeEvKm: rangeEv,
                rangeTotalKm: rangeTotal,
                fuelPct: intValue(raw, "oilSurplus", min: 0, max: 100),
                sohPct: nil,
                cycles: nil,
                auxVoltage12v: nil,
                tempC: nil
            ),
            doors: DoorsState(
                locked: lockState(raw),
                childLock: nil,
                frontLeft: doorState(raw, "frontLeftDoor"),
                frontRight: doorState(raw, "frontRightDoor"),
                rearLeft: doorState(raw, "backLeftDoor"),
                rearRight: doorState(raw, "backRightDoor"),
                trunk: doorState(raw, "trunkDoor"),
                hood: doorState(raw, "hood")
            ),
            windows: WindowsState(
                frontLeft: nil,
                frontRight: nil,
                rearLeft: nil,
                rearRight: nil
            ),
            sunroof: SunroofState(openPct: nil, shadePct: nil),
            climate: ClimateState(
                on: airState(raw),
                targetTempC: number(raw, "lAreaTemp"),
                fanLevel: nil,
                mode: nil,
                defrost: nil,
                recirculation: nil,
                seatHeatDriver: intValue(raw, "dSeatHeatingState", min: 0, max: 3),
                seatVentDriver: intValue(raw, "dSeatVentilateState", min: 0, max: 3),
                seatHeatPassenger: intValue(raw, "pSeatHeatingState", min: 0, max: 3),
                seatVentPassenger: intValue(raw, "pSeatVentilateState", min: 0, max: 3),
                wheelHeat: wheelHeat(raw),
                cabinTempC: number(raw, "inCarTemperature"),
                outsideTempC: nil
            ),
            tires: TiresState(
                unit: "kpa",
                fl: tirePressure(raw, "leftFrontTyrekPa"),
                fr: tirePressure(raw, "rightFrontTyrekPa"),
                rl: tirePressure(raw, "leftRearTyrekPa"),
                rr: tirePressure(raw, "rightRearTyrekPa"),
                warning: tireWarning,
                warningWheel: tireFlags.first(where: { $0.1 == true })?.0
            ),
            charging: ChargingState(
                plugged: nil,
                charging: nil,
                powerKw: nil,
                limitPct: nil,
                sessionKwh: nil,
                remainMinutes: intValue(raw, "remainingCharge", min: 0, max: 100_000),
                schedule: nil,
                batteryPreheat: nil
            ),
            location: LocationState(
                lat: hasLocation ? latitude : nil,
                lng: hasLocation ? longitude : nil,
                address: nil,
                parkingSpot: nil,
                updatedAt: hasLocation ? lastSeenAt : nil
            ),
            security: SecurityState(
                sentryOn: nil,
                sentrySensitivity: nil,
                geofenceEnabled: nil,
                geofenceRadiusM: nil,
                alarmActive: nil
            ),
            capabilities: capabilities,
            reportedAt: reportedAt,
            telemetry: extendedTelemetry(raw)
        )
    }

    private static func extendedTelemetry(_ raw: [String: Any]) -> [TelemetryField] {
        [
            numericField(raw, "vcuFuelMileage", group: "range", label: "燃油续航", unit: "km", min: 0, max: 10_000_000, grouped: true),
            numericField(raw, "vcuElectricitymileageCltc", group: "range", label: "纯电续航·CLTC", unit: "km", min: 0, max: 10_000_000, grouped: true),
            numericField(raw, "vcuElectricitymileageWltc", group: "range", label: "纯电续航·WLTC", unit: "km", min: 0, max: 10_000_000, grouped: true),
            numericField(raw, "vcuFuelMileageCltc", group: "range", label: "燃油续航·CLTC", unit: "km", min: 0, max: 10_000_000, grouped: true),
            numericField(raw, "vcuFuelMileageWltc", group: "range", label: "燃油续航·WLTC", unit: "km", min: 0, max: 10_000_000, grouped: true),

            numericField(raw, "odometer", group: "drive", label: "总里程", unit: "km", min: 0, max: 10_000_000, grouped: true),
            enumField(raw, "gearState", group: "drive", label: "挡位", mappings: ["10": "P", "11": "R", "13": "D"], fallbackToRaw: true),
            numericField(raw, "speedCar", group: "drive", label: "车速", unit: "km/h", min: 0, max: 500),
            enumField(raw, "hVoltageState", group: "drive", label: "高压系统状态", mappings: ["0": "断开", "1": "接通"]),
            enumField(raw, "electricityCall", group: "drive", label: "电量提醒标记", mappings: ["0": "正常", "1": "有提醒"]),

            enumField(raw, "chargingCoverState", group: "chargingInput", label: "充电口状态", mappings: ["0": "关闭", "1": "打开"]),
            numericField(raw, "acCurrent", group: "chargingInput", label: "交流充电电流", unit: "A", min: 0, max: 2000),
            numericField(raw, "acVoltage", group: "chargingInput", label: "交流充电电压", unit: "V", min: 0, max: 2000),
            TelemetryField(key: "acPower", group: "chargingInput", label: "慢充功率", value: acPowerValue(raw), unit: "kW"),

            numericField(raw, "averageElectricity", group: "efficiency", label: "平均电耗", unit: "kWh/100km", min: 0, max: 1000),
            numericField(raw, "averageFuel", group: "efficiency", label: "平均油耗", unit: "L/100km", min: 0, max: 1000),

            numericField(raw, "afterChargingMileage", group: "sinceCharge", label: "充电后行驶里程", unit: "km", min: 0, max: 10_000_000, grouped: true),
            numericField(raw, "afterChargingAverageEnergy", group: "sinceCharge", label: "充电后平均电耗", unit: "kWh/100km", min: 0, max: 1000),
            numericField(raw, "afterChargingAverageSpeed", group: "sinceCharge", label: "充电后平均车速", unit: "km/h", min: 0, max: 500),

            numericField(raw, "afterAddOilMileage", group: "sinceRefuel", label: "加油后行驶里程", unit: "km", min: 0, max: 10_000_000, grouped: true),
            numericField(raw, "afterAddOilAverageEnergy", group: "sinceRefuel", label: "加油后平均能耗", unit: "L/100km", min: 0, max: 1000),
            numericField(raw, "afterAddOilAverageSpeed", group: "sinceRefuel", label: "加油后平均车速", unit: "km/h", min: 0, max: 500),

            numericField(raw, "afterEnergyLowVoltageRate", group: "energyBreakdown", label: "能量分配·低压", unit: "%", min: 0, max: 100),
            numericField(raw, "afterEnergyOtherRate", group: "energyBreakdown", label: "能量分配·其他", unit: "%", min: 0, max: 100),
            numericField(raw, "afterEnergyThermalRate", group: "energyBreakdown", label: "能量分配·空调", unit: "%", min: 0, max: 100),
            numericField(raw, "afterEnergyTravelRate", group: "energyBreakdown", label: "能量分配·行驶", unit: "%", min: 0, max: 100),

            numericField(raw, "lFrontTyre", group: "tireBar", label: "左前胎压", unit: "bar", min: 0.5, max: 100),
            numericField(raw, "rFrontTyre", group: "tireBar", label: "右前胎压", unit: "bar", min: 0.5, max: 100),
            numericField(raw, "lRearTyre", group: "tireBar", label: "左后胎压", unit: "bar", min: 0.5, max: 100),
            numericField(raw, "rRearTyre", group: "tireBar", label: "右后胎压", unit: "bar", min: 0.5, max: 100),
            numericField(raw, "lFrontTyreTemp", group: "tireTemp", label: "左前胎温", unit: "°C", min: -50, max: 150),
            numericField(raw, "rFrontTyreTemp", group: "tireTemp", label: "右前胎温", unit: "°C", min: -50, max: 150),
            numericField(raw, "lRearTyreTemp", group: "tireTemp", label: "左后胎温", unit: "°C", min: -50, max: 150),
            numericField(raw, "rRearTyreTemp", group: "tireTemp", label: "右后胎温", unit: "°C", min: -50, max: 150),

            seatField(raw, "lSeatHeatingState2", label: "左后座椅加热"),
            seatField(raw, "lSeatVentilateState2", label: "左后座椅通风"),
            seatField(raw, "mSeatHeatingState2", label: "中排座椅加热"),
            seatField(raw, "mSeatVentilateState2", label: "中排座椅通风"),
            seatField(raw, "rSeatHeatingState2", label: "右后座椅加热"),
            seatField(raw, "rSeatVentilateState2", label: "右后座椅通风"),

            rawField(raw, "frontLeftWindowState", group: "pendingBody", label: "左前车窗", unit: ""),
            rawField(raw, "frontRightWindowState", group: "pendingBody", label: "右前车窗", unit: ""),
            rawField(raw, "backLeftWindowState", group: "pendingBody", label: "左后车窗", unit: ""),
            rawField(raw, "backRightWindowState", group: "pendingBody", label: "右后车窗", unit: ""),
            rawField(raw, "sunshadeOpening", group: "pendingBody", label: "遮阳帘开度", unit: "%"),
            rawField(raw, "sunshadeMoveState", group: "pendingBody", label: "遮阳帘动作状态", unit: ""),
            rawField(raw, "fWinHeatingState", group: "pendingBody", label: "前风挡加热", unit: ""),
            rawField(raw, "rWinHeatingState", group: "pendingBody", label: "后风挡加热", unit: ""),
            rawField(raw, "rearviewMirrorHeatingState", group: "pendingBody", label: "后视镜加热", unit: ""),
            rawField(raw, "frontTrunkState", group: "pendingBody", label: "前备箱", unit: ""),
            rawField(raw, "gloveBoxState", group: "pendingBody", label: "手套箱", unit: ""),
            rawField(raw, "trunkLock", group: "pendingBody", label: "后备箱锁", unit: ""),
            rawField(raw, "liftgateOperateState", group: "pendingBody", label: "尾门动作状态", unit: ""),
            rawField(raw, "carSpoilerState", group: "pendingBody", label: "尾翼状态", unit: ""),
            rawField(raw, "engineState", group: "pendingBody", label: "发动机", unit: ""),
            rawField(raw, "airPur", group: "pendingBody", label: "空气净化", unit: ""),

            rawField(raw, "chargingFlag", group: "pendingCharging", label: "充电状态", unit: ""),
            rawField(raw, "chargingGun", group: "pendingCharging", label: "充电枪", unit: ""),
            rawField(raw, "chargingGunDc", group: "pendingCharging", label: "直流充电枪", unit: ""),
            rawField(raw, "chargingStationCurrent", group: "pendingCharging", label: "充电桩电流", unit: "A"),
            rawField(raw, "chargingStationVoltage", group: "pendingCharging", label: "充电桩电压", unit: "V"),
            rawField(raw, "bmsState", group: "pendingCharging", label: "电池状态", unit: ""),
            rawField(raw, "totalVoltage", group: "pendingCharging", label: "总电压", unit: "V"),
            rawField(raw, "totalCurrent", group: "pendingCharging", label: "总电流", unit: "A"),
            rawField(raw, "batteryPackInsulation", group: "pendingCharging", label: "电池包绝缘电阻", unit: ""),

            rawField(raw, "averageElectricityNew", group: "pendingEnergy", label: "平均电耗(原始精度)", unit: "kWh/100km"),
            rawField(raw, "averageFuelRev", group: "pendingEnergy", label: "平均油耗(增程)", unit: "L/100km"),
            rawField(raw, "averageFuelRevNew", group: "pendingEnergy", label: "平均油耗(增程,原始精度)", unit: "L/100km"),
            rawField(raw, "avgEnergyLoss", group: "pendingEnergy", label: "平均能量损耗", unit: "kWh/100km"),
            rawField(raw, "comprehensiveMileage", group: "pendingEnergy", label: "综合续航", unit: "km"),
            rawField(raw, "comprehensiveMileageCltc", group: "pendingEnergy", label: "综合续航·CLTC", unit: "km"),
            rawField(raw, "comprehensiveMileageWltc", group: "pendingEnergy", label: "综合续航·WLTC", unit: "km"),
            rawField(raw, "oilOdometer", group: "pendingEnergy", label: "燃油里程", unit: "km"),
            rawField(raw, "electricitymileage", group: "pendingEnergy", label: "纯电续航(旧口径)", unit: "km"),
            rawField(raw, "electricitymileageCltc", group: "pendingEnergy", label: "纯电续航·CLTC(旧口径)", unit: "km"),
            rawField(raw, "electricitymileageWltc", group: "pendingEnergy", label: "纯电续航·WLTC(旧口径)", unit: "km"),
            rawField(raw, "fuelMileage", group: "pendingEnergy", label: "燃油续航(旧口径)", unit: "km"),
            rawField(raw, "fuelMileageCltc", group: "pendingEnergy", label: "燃油续航·CLTC(旧口径)", unit: "km"),
            rawField(raw, "fuelMileageWltc", group: "pendingEnergy", label: "燃油续航·WLTC(旧口径)", unit: "km"),

            rawField(raw, "carExecuteTime", group: "pendingSystem", label: "指令执行时间", unit: ""),
            rawField(raw, "carReadyId", group: "pendingSystem", label: "车辆就绪ID", unit: ""),
            rawField(raw, "carReadyStatus", group: "pendingSystem", label: "车辆就绪状态", unit: ""),
            rawField(raw, "conditionTypeFlag", group: "pendingSystem", label: "车况类型标记", unit: ""),
            rawField(raw, "powerOnCountingStatus", group: "pendingSystem", label: "上电计时状态", unit: ""),

            rawField(raw, "carAntiTheftState", group: "pendingSecurity", label: "防盗状态", unit: ""),
            rawField(raw, "sentinelMode", group: "pendingSecurity", label: "哨兵模式", unit: ""),
        ]
    }

    private static func seatField(_ raw: [String: Any], _ key: String, label: String) -> TelemetryField {
        enumField(
            raw,
            key,
            group: "rearSeats",
            label: label,
            mappings: ["0": "关闭", "1": "一档", "2": "二档", "3": "三档"]
        )
    }

    private static func enumField(
        _ raw: [String: Any],
        _ key: String,
        group: String,
        label: String,
        mappings: [String: String],
        fallbackToRaw: Bool = false
    ) -> TelemetryField {
        let rawValue = text(raw, key)
        var value: String?
        if let rawValue = rawValue {
            value = mappings[rawValue] ?? (fallbackToRaw ? rawValue : nil)
        }
        return TelemetryField(key: key, group: group, label: label, value: value, unit: "")
    }

    private static func numericField(
        _ raw: [String: Any],
        _ key: String,
        group: String,
        label: String,
        unit: String,
        min: Double,
        max: Double,
        grouped: Bool = false
    ) -> TelemetryField {
        var value: String?
        if let number = number(raw, key), number.isFinite, number >= min, number <= max {
            value = grouped ? groupedNumber(number) : VehicleFormatting.compactNumber(number)
        }
        return TelemetryField(key: key, group: group, label: label, value: value, unit: unit)
    }

    private static func rawField(
        _ raw: [String: Any],
        _ key: String,
        group: String,
        label: String,
        unit: String
    ) -> TelemetryField {
        TelemetryField(key: key, group: group, label: label, value: text(raw, key), unit: unit)
    }

    private static func groupedNumber(_ value: Double) -> String {
        if value.truncatingRemainder(dividingBy: 1) == 0 {
            return VehicleFormatting.number(Int(value))
        }
        return VehicleFormatting.compactNumber(value)
    }

    private static func acPowerValue(_ raw: [String: Any]) -> String? {
        if let current = number(raw, "acCurrent"),
           let voltage = number(raw, "acVoltage"),
           current.isFinite,
           voltage.isFinite,
           current >= 0,
           current <= 2000,
           voltage >= 0,
           voltage <= 2000 {
            let power = (current <= 0 || voltage <= 0) ? 0 : current * voltage / 1000
            return VehicleFormatting.compactNumber(power)
        }
        if let power = number(raw, "acPower"), power.isFinite, power >= 0, power <= 1000 {
            return VehicleFormatting.compactNumber(power)
        }
        return nil
    }

    private static func lockState(_ raw: [String: Any]) -> Bool? {
        switch text(raw, "doorLock") ?? "" {
        case "0": return true
        case "1": return false
        default: return nil
        }
    }

    private static func airState(_ raw: [String: Any]) -> Bool? {
        switch text(raw, "airState") ?? "" {
        case "0": return true
        case "1": return false
        default: return nil
        }
    }

    private static func wheelHeat(_ raw: [String: Any]) -> Bool? {
        switch intValue(raw, "steerWheelHeatLevel", min: 0, max: 4) ?? -1 {
        case 1, 2, 3: return true
        case 4: return false
        default: return nil
        }
    }

    private static func doorState(_ raw: [String: Any], _ key: String) -> String? {
        switch text(raw, key) ?? "" {
        case "0": return "closed"
        case "1": return "open"
        default: return nil
        }
    }

    private static func flag(_ raw: [String: Any], _ key: String) -> Bool? {
        switch text(raw, key) ?? "" {
        case "0": return false
        case "1": return true
        default: return nil
        }
    }

    private static func coordinate(
        _ raw: [String: Any],
        _ key: String,
        min: Double,
        max: Double
    ) -> Double? {
        guard let value = number(raw, key), value.isFinite, value >= min, value <= max else {
            return nil
        }
        return value
    }

    private static func tirePressure(_ raw: [String: Any], _ key: String) -> Double? {
        guard let value = number(raw, key), value.isFinite, value > 0, value <= 2000 else {
            return nil
        }
        return value
    }

    private static func intValue(_ raw: [String: Any], _ key: String, min: Int, max: Int) -> Int? {
        guard let value = number(raw, key), value.isFinite,
              value >= Double(min), value <= Double(max) else {
            return nil
        }
        return Int(value)
    }

    private static func number(_ raw: [String: Any], _ key: String) -> Double? {
        guard let value = rawValue(raw, key) else {
            return nil
        }
        if let number = value as? NSNumber {
            return number.doubleValue
        }
        if let string = value as? String {
            return Double(string.trimmingCharacters(in: .whitespacesAndNewlines))
        }
        return nil
    }

    private static func text(_ raw: [String: Any], _ key: String) -> String? {
        guard let value = rawValue(raw, key) else {
            return nil
        }
        if let string = value as? String {
            let trimmed = string.trimmingCharacters(in: .whitespacesAndNewlines)
            return trimmed.isEmpty ? nil : trimmed
        }
        if let number = value as? NSNumber {
            return number.stringValue
        }
        return nil
    }

    private static func rawValue(_ raw: [String: Any], _ key: String) -> Any? {
        guard let value = raw[key], !(value is NSNull) else {
            return nil
        }
        return value
    }

    private static func parseTimestamp(_ value: String?, timeZone: TimeZone) -> String? {
        let text = value?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        guard !text.isEmpty else {
            return nil
        }
        let local = DateFormatter()
        local.locale = Locale(identifier: "en_US_POSIX")
        local.timeZone = timeZone
        for format in ["yyyy-MM-dd HH:mm:ss", "yyyy-MM-dd'T'HH:mm:ss"] {
            local.dateFormat = format
            if let date = local.date(from: text) {
                return isoString(date)
            }
        }
        let iso = ISO8601DateFormatter()
        iso.formatOptions = [.withInternetDateTime]
        if let date = iso.date(from: text) {
            return isoString(date)
        }
        iso.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let date = iso.date(from: text) {
            return isoString(date)
        }
        return nil
    }

    private static func isoString(_ date: Date) -> String {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        return formatter.string(from: date)
    }
}

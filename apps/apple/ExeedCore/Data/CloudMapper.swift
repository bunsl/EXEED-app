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
            capabilities: capabilities
        )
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

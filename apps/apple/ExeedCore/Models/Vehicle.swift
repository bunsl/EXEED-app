import Foundation

public struct VehicleSummary: Codable, Equatable, Sendable, Identifiable {
    public let id: String
    public let vinSuffix: String
    public let brand: String
    public let series: String?
    public let trim: String?
    public let modelYear: Int?
    public let powerType: String?
    public let nickname: String?
    public let role: String?
    public let online: Bool?
}

public struct BatteryState: Codable, Equatable, Sendable {
    public let soc: Int?
    public let rangeEvKm: Int?
    public let rangeTotalKm: Int?
    public let fuelPct: Int?
    public let sohPct: Double?
    public let cycles: Int?
    public let auxVoltage12v: Double?
    public let tempC: Double?
}

public struct DoorsState: Codable, Equatable, Sendable {
    public let locked: Bool?
    public let childLock: Bool?
    public let frontLeft: String?
    public let frontRight: String?
    public let rearLeft: String?
    public let rearRight: String?
    public let trunk: String?
    public let hood: String?
}

public struct WindowsState: Codable, Equatable, Sendable {
    public let frontLeft: Int?
    public let frontRight: Int?
    public let rearLeft: Int?
    public let rearRight: Int?
}

public struct SunroofState: Codable, Equatable, Sendable {
    public let openPct: Int?
    public let shadePct: Int?
}

public struct ClimateState: Codable, Equatable, Sendable {
    public let on: Bool?
    public let targetTempC: Double?
    public let fanLevel: Int?
    public let mode: String?
    public let defrost: Bool?
    public let recirculation: Bool?
    public let seatHeatDriver: Int?
    public let seatVentDriver: Int?
    public let seatHeatPassenger: Int?
    public let seatVentPassenger: Int?
    public let wheelHeat: Bool?
    public let cabinTempC: Double?
    public let outsideTempC: Double?
}

public struct TiresState: Codable, Equatable, Sendable {
    public let unit: String
    public let fl: Double?
    public let fr: Double?
    public let rl: Double?
    public let rr: Double?
    public let warning: Bool?
    public let warningWheel: String?
}

public struct ChargingSchedule: Codable, Equatable, Sendable {
    public let enabled: Bool
    public let startTime: String
    public let repeatRule: String

    enum CodingKeys: String, CodingKey {
        case enabled
        case startTime
        case repeatRule = "repeat"
    }
}

public struct ChargingState: Codable, Equatable, Sendable {
    public let plugged: Bool?
    public let charging: Bool?
    public let powerKw: Double?
    public let limitPct: Int?
    public let sessionKwh: Double?
    public let remainMinutes: Int?
    public let schedule: ChargingSchedule?
    public let batteryPreheat: Bool?
}

public struct LocationState: Codable, Equatable, Sendable {
    public let lat: Double?
    public let lng: Double?
    public let address: String?
    public let parkingSpot: String?
    public let updatedAt: String?
}

public struct SecurityState: Codable, Equatable, Sendable {
    public let sentryOn: Bool?
    public let sentrySensitivity: Int?
    public let geofenceEnabled: Bool?
    public let geofenceRadiusM: Int?
    public let alarmActive: Bool?
}

public struct TelemetryField: Codable, Equatable, Sendable, Identifiable {
    public let key: String
    public let group: String
    public let label: String
    public let value: String?
    public let unit: String

    public var id: String { key }

    public init(key: String, group: String, label: String, value: String?, unit: String) {
        self.key = key
        self.group = group
        self.label = label
        self.value = value
        self.unit = unit
    }
}

public struct VehicleStatus: Codable, Equatable, Sendable {
    public let vehicleId: String
    public let provider: String
    public let readOnly: Bool
    public let sample: Bool
    public let online: Bool?
    public let lastSeenAt: String?
    public let updatedAt: String
    public let battery: BatteryState
    public let doors: DoorsState
    public let windows: WindowsState
    public let sunroof: SunroofState
    public let climate: ClimateState
    public let tires: TiresState
    public let charging: ChargingState
    public let location: LocationState
    public let security: SecurityState
    public let capabilities: [String]
    public let reportedAt: String?
    public let telemetry: [TelemetryField]
}

package com.example.exeed.model

data class VehicleSummary(
    val id: String,
    val vinSuffix: String,
    val brand: String,
    val series: String?,
    val trim: String?,
    val modelYear: Int?,
    val powerType: String?,
    val nickname: String?,
    val role: String?,
    val online: Boolean?,
)

data class BatteryState(
    val soc: Int?,
    val rangeEvKm: Int?,
    val rangeTotalKm: Int?,
    val fuelPct: Int?,
    val sohPct: Double?,
    val cycles: Int?,
    val auxVoltage12v: Double?,
    val tempC: Double?,
)

data class DoorsState(
    val locked: Boolean?,
    val childLock: Boolean?,
    val frontLeft: String?,
    val frontRight: String?,
    val rearLeft: String?,
    val rearRight: String?,
    val trunk: String?,
    val hood: String?,
)

data class WindowsState(
    val frontLeft: Int?,
    val frontRight: Int?,
    val rearLeft: Int?,
    val rearRight: Int?,
)

data class SunroofState(
    val openPct: Int?,
    val shadePct: Int?,
)

data class ClimateState(
    val on: Boolean?,
    val targetTempC: Double?,
    val fanLevel: Int?,
    val mode: String?,
    val defrost: Boolean?,
    val recirculation: Boolean?,
    val seatHeatDriver: Int?,
    val seatVentDriver: Int?,
    val seatHeatPassenger: Int?,
    val seatVentPassenger: Int?,
    val wheelHeat: Boolean?,
    val cabinTempC: Double?,
    val outsideTempC: Double?,
)

data class TiresState(
    val unit: String,
    val fl: Double?,
    val fr: Double?,
    val rl: Double?,
    val rr: Double?,
    val warning: Boolean?,
    val warningWheel: String?,
)

data class ChargingSchedule(
    val enabled: Boolean,
    val startTime: String,
    val repeat: String,
)

data class ChargingState(
    val plugged: Boolean?,
    val charging: Boolean?,
    val powerKw: Double?,
    val limitPct: Int?,
    val sessionKwh: Double?,
    val remainMinutes: Int?,
    val schedule: ChargingSchedule?,
    val batteryPreheat: Boolean?,
)

data class LocationState(
    val lat: Double?,
    val lng: Double?,
    val address: String?,
    val parkingSpot: String?,
    val updatedAt: String?,
)

data class SecurityState(
    val sentryOn: Boolean?,
    val sentrySensitivity: Int?,
    val geofenceEnabled: Boolean?,
    val geofenceRadiusM: Int?,
    val alarmActive: Boolean?,
)

data class TelemetryField(
    val key: String,
    val group: String,
    val label: String,
    val value: String?,
    val unit: String,
)

data class VehicleStatus(
    val vehicleId: String,
    val provider: String,
    val readOnly: Boolean,
    val sample: Boolean,
    val online: Boolean?,
    val lastSeenAt: String?,
    val updatedAt: String,
    val battery: BatteryState,
    val doors: DoorsState,
    val windows: WindowsState,
    val sunroof: SunroofState,
    val climate: ClimateState,
    val tires: TiresState,
    val charging: ChargingState,
    val location: LocationState,
    val security: SecurityState,
    val capabilities: List<String>,
    val reportedAt: String? = null,
    val telemetry: List<TelemetryField> = emptyList(),
)

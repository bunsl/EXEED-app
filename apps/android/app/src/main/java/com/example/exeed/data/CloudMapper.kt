package com.example.exeed.data

import com.example.exeed.model.BatteryState
import com.example.exeed.model.ChargingState
import com.example.exeed.model.ClimateState
import com.example.exeed.model.DoorsState
import com.example.exeed.model.LocationState
import com.example.exeed.model.SecurityState
import com.example.exeed.model.SunroofState
import com.example.exeed.model.TiresState
import com.example.exeed.model.VehicleStatus
import com.example.exeed.model.VehicleSummary
import com.example.exeed.model.WindowsState
import com.example.exeed.protocol.CloudSnapshot
import com.example.exeed.protocol.CloudVehicleRecord
import java.security.MessageDigest
import java.time.Instant
import java.time.LocalDateTime
import java.time.OffsetDateTime
import java.time.ZoneId
import java.time.format.DateTimeFormatter
import java.time.format.DateTimeParseException
import java.util.Locale
import org.json.JSONObject

/**
 * Maps confirmed raw EXEED fields into the canonical read-only model.
 * Unconfirmed fields remain null instead of being guessed; the raw snapshot is
 * still available from the protocol layer for diagnostics and future mapping.
 */
object CloudMapper {
    fun vehicleIdForVin(vin: String): String {
        val digest = MessageDigest.getInstance("SHA-256")
            .digest(("exeed:" + vin).toByteArray(Charsets.UTF_8))
        val suffix = digest.take(12)
            .joinToString("") { "%02x".format(Locale.US, it.toInt() and 0xff) }
        return "vin-$suffix"
    }

    fun toVehicleSummary(record: CloudVehicleRecord): VehicleSummary {
        return VehicleSummary(
            id = vehicleIdForVin(record.vin),
            vinSuffix = if (record.vin.length > 6) record.vin.takeLast(6) else record.vin.takeLast(2),
            brand = "EXEED",
            series = null,
            trim = null,
            modelYear = null,
            powerType = null,
            nickname = null,
            role = null,
            online = null,
        )
    }

    fun toStatus(
        snapshot: CloudSnapshot,
        vehicleId: String,
        updatedAt: Instant = Instant.now(),
        rawTimeZone: ZoneId = ZoneId.systemDefault(),
    ): VehicleStatus {
        val raw = snapshot.raw
        val lastSeenAt = parseTimestamp(text(raw, "systemDatetime"), rawTimeZone)
        val rangeEv = intValue(raw, "vcuElectricitymileage", 0, 10_000_000)
        val fuelRange = intValue(raw, "vcuFuelMileage", 0, 10_000_000)
        val rangeTotal = if (rangeEv != null && fuelRange != null) rangeEv + fuelRange else null
        val online = when (text(raw, "online")) {
            "0" -> false
            "1" -> true
            else -> null
        }

        val tireFlags = listOf(
            "FL" to flag(raw, "lFrontTyreCall"),
            "FR" to flag(raw, "rFrontTyreCall"),
            "RL" to flag(raw, "lRearTyreCall"),
            "RR" to flag(raw, "rRearTyreCall"),
        )
        val knownTireFlags = tireFlags.filter { it.second != null }
        val tireWarning = when {
            knownTireFlags.any { it.second == true } -> true
            knownTireFlags.isEmpty() -> null
            knownTireFlags.size == tireFlags.size -> false
            else -> null
        }

        val latitude = coordinate(raw, "lat", -90.0, 90.0)
        val longitude = coordinate(raw, "lon", -180.0, 180.0)
        val hasLocation = latitude != null && longitude != null && !(latitude == 0.0 && longitude == 0.0)

        val capabilities = buildList {
            add("status.read")
            if (hasLocation) {
                add("location.read")
            }
        }

        return VehicleStatus(
            vehicleId = vehicleId,
            provider = "cloud",
            readOnly = true,
            sample = false,
            online = online,
            lastSeenAt = lastSeenAt,
            updatedAt = updatedAt.toString(),
            battery = BatteryState(
                soc = intValue(raw, "electricitySurplus", 0, 100),
                rangeEvKm = rangeEv,
                rangeTotalKm = rangeTotal,
                fuelPct = intValue(raw, "oilSurplus", 0, 100),
                sohPct = null,
                cycles = null,
                auxVoltage12v = null,
                tempC = null,
            ),
            doors = DoorsState(
                locked = lockState(raw),
                childLock = null,
                frontLeft = doorState(raw, "frontLeftDoor"),
                frontRight = doorState(raw, "frontRightDoor"),
                rearLeft = doorState(raw, "backLeftDoor"),
                rearRight = doorState(raw, "backRightDoor"),
                trunk = doorState(raw, "trunkDoor"),
                hood = doorState(raw, "hood"),
            ),
            windows = WindowsState(
                frontLeft = null,
                frontRight = null,
                rearLeft = null,
                rearRight = null,
            ),
            sunroof = SunroofState(openPct = null, shadePct = null),
            climate = ClimateState(
                on = when (text(raw, "airState")) {
                    "0" -> true
                    "1" -> false
                    else -> null
                },
                targetTempC = number(raw, "lAreaTemp"),
                fanLevel = null,
                mode = null,
                defrost = null,
                recirculation = null,
                seatHeatDriver = intValue(raw, "dSeatHeatingState", 0, 3),
                seatVentDriver = intValue(raw, "dSeatVentilateState", 0, 3),
                seatHeatPassenger = intValue(raw, "pSeatHeatingState", 0, 3),
                seatVentPassenger = intValue(raw, "pSeatVentilateState", 0, 3),
                wheelHeat = when (intValue(raw, "steerWheelHeatLevel", 0, 4)) {
                    1, 2, 3 -> true
                    4 -> false
                    else -> null
                },
                cabinTempC = number(raw, "inCarTemperature"),
                outsideTempC = null,
            ),
            tires = TiresState(
                unit = "kpa",
                fl = tirePressure(raw, "leftFrontTyrekPa"),
                fr = tirePressure(raw, "rightFrontTyrekPa"),
                rl = tirePressure(raw, "leftRearTyrekPa"),
                rr = tirePressure(raw, "rightRearTyrekPa"),
                warning = tireWarning,
                warningWheel = tireFlags.firstOrNull { it.second == true }?.first,
            ),
            charging = ChargingState(
                plugged = null,
                charging = null,
                powerKw = null,
                limitPct = null,
                sessionKwh = null,
                remainMinutes = intValue(raw, "remainingCharge", 0, 100_000),
                schedule = null,
                batteryPreheat = null,
            ),
            location = LocationState(
                lat = if (hasLocation) latitude else null,
                lng = if (hasLocation) longitude else null,
                address = null,
                parkingSpot = null,
                updatedAt = if (hasLocation) lastSeenAt else null,
            ),
            security = SecurityState(
                sentryOn = null,
                sentrySensitivity = null,
                geofenceEnabled = null,
                geofenceRadiusM = null,
                alarmActive = null,
            ),
            capabilities = capabilities,
        )
    }

    private fun parseTimestamp(value: String?, zone: ZoneId): String? {
        val text = value?.trim().orEmpty()
        if (text.isEmpty()) {
            return null
        }
        val localFormats = listOf(
            DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm:ss"),
            DateTimeFormatter.ISO_LOCAL_DATE_TIME,
        )
        for (formatter in localFormats) {
            try {
                return LocalDateTime.parse(text, formatter).atZone(zone).toInstant().toString()
            } catch (_: DateTimeParseException) {
                // Try the next recognized format.
            }
        }
        try {
            return OffsetDateTime.parse(text.replace(' ', 'T')).toInstant().toString()
        } catch (_: DateTimeParseException) {
            // Fall through to the final parse attempt.
        }
        return try {
            Instant.parse(text).toString()
        } catch (_: DateTimeParseException) {
            null
        }
    }

    private fun lockState(raw: JSONObject): Boolean? = when (text(raw, "doorLock")) {
        "0" -> true
        "1" -> false
        else -> null
    }

    private fun doorState(raw: JSONObject, key: String): String? = when (text(raw, key)) {
        "0" -> "closed"
        "1" -> "open"
        else -> null
    }

    private fun flag(raw: JSONObject, key: String): Boolean? = when (text(raw, key)) {
        "0" -> false
        "1" -> true
        else -> null
    }

    private fun coordinate(raw: JSONObject, key: String, min: Double, max: Double): Double? {
        val value = number(raw, key) ?: return null
        if (!value.isFinite() || value < min || value > max) {
            return null
        }
        return value
    }

    private fun tirePressure(raw: JSONObject, key: String): Double? {
        val value = number(raw, key) ?: return null
        if (!value.isFinite() || value <= 0.0 || value > 2000.0) {
            return null
        }
        return value
    }

    private fun intValue(raw: JSONObject, key: String, min: Int, max: Int): Int? {
        val value = number(raw, key) ?: return null
        if (!value.isFinite() || value < min.toDouble() || value > max.toDouble()) {
            return null
        }
        return value.toInt()
    }

    private fun number(raw: JSONObject, key: String): Double? {
        return when (val value = rawValue(raw, key)) {
            is Number -> value.toDouble()
            is String -> value.trim().toDoubleOrNull()
            else -> null
        }
    }

    private fun text(raw: JSONObject, key: String): String? {
        return when (val value = rawValue(raw, key)) {
            is String -> value.trim().takeIf { it.isNotEmpty() }
            is Number -> value.toString()
            else -> null
        }
    }

    private fun rawValue(raw: JSONObject, key: String): Any? {
        if (!raw.has(key) || raw.isNull(key)) {
            return null
        }
        return raw.get(key)
    }
}

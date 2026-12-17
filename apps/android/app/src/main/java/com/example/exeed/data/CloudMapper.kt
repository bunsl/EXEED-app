package com.example.exeed.data

import com.example.exeed.model.BatteryState
import com.example.exeed.model.ChargingState
import com.example.exeed.model.ClimateState
import com.example.exeed.model.DoorsState
import com.example.exeed.model.LocationState
import com.example.exeed.model.SecurityState
import com.example.exeed.model.SunroofState
import com.example.exeed.model.TiresState
import com.example.exeed.model.TelemetryField
import com.example.exeed.model.VehicleStatus
import com.example.exeed.model.VehicleSummary
import com.example.exeed.model.WindowsState
import com.example.exeed.protocol.CloudSnapshot
import com.example.exeed.protocol.CloudVehicleRecord
import com.example.exeed.util.compactNumber
import com.example.exeed.util.formatNumber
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
        val reportedAt = parseTimestamp(text(raw, "time"), rawTimeZone)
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
            reportedAt = reportedAt,
            telemetry = extendedTelemetry(raw),
        )
    }

    /**
     * Confirmed EXEED-Ha fields that do not have a dedicated canonical property.
     * Every entry is emitted even when the cloud response omits it, so pages can
     * render the field and show an explicit unknown state.
     */
    private fun extendedTelemetry(raw: JSONObject): List<TelemetryField> = listOf(
        numericField(raw, "vcuFuelMileage", "range", "燃油续航", "km", 0.0, 10_000_000.0, grouped = true),
        numericField(raw, "vcuElectricitymileageCltc", "range", "纯电续航·CLTC", "km", 0.0, 10_000_000.0, grouped = true),
        numericField(raw, "vcuElectricitymileageWltc", "range", "纯电续航·WLTC", "km", 0.0, 10_000_000.0, grouped = true),
        numericField(raw, "vcuFuelMileageCltc", "range", "燃油续航·CLTC", "km", 0.0, 10_000_000.0, grouped = true),
        numericField(raw, "vcuFuelMileageWltc", "range", "燃油续航·WLTC", "km", 0.0, 10_000_000.0, grouped = true),

        numericField(raw, "odometer", "drive", "总里程", "km", 0.0, 10_000_000.0, grouped = true),
        enumField(
            raw = raw,
            key = "gearState",
            group = "drive",
            label = "挡位",
            mappings = mapOf("10" to "P", "11" to "R", "13" to "D"),
            fallbackToRaw = true,
        ),
        numericField(raw, "speedCar", "drive", "车速", "km/h", 0.0, 500.0),
        enumField(
            raw = raw,
            key = "hVoltageState",
            group = "drive",
            label = "高压系统状态",
            mappings = mapOf("0" to "断开", "1" to "接通"),
        ),
        enumField(
            raw = raw,
            key = "electricityCall",
            group = "drive",
            label = "电量提醒标记",
            mappings = mapOf("0" to "正常", "1" to "有提醒"),
        ),

        enumField(
            raw = raw,
            key = "chargingCoverState",
            group = "chargingInput",
            label = "充电口状态",
            mappings = mapOf("0" to "关闭", "1" to "打开"),
        ),
        numericField(raw, "acCurrent", "chargingInput", "交流充电电流", "A", 0.0, 2000.0),
        numericField(raw, "acVoltage", "chargingInput", "交流充电电压", "V", 0.0, 2000.0),
        TelemetryField(
            key = "acPower",
            group = "chargingInput",
            label = "慢充功率",
            value = acPowerValue(raw),
            unit = "kW",
        ),

        numericField(raw, "averageElectricity", "efficiency", "平均电耗", "kWh/100km", 0.0, 1000.0),
        numericField(raw, "averageFuel", "efficiency", "平均油耗", "L/100km", 0.0, 1000.0),

        numericField(raw, "afterChargingMileage", "sinceCharge", "充电后行驶里程", "km", 0.0, 10_000_000.0, grouped = true),
        numericField(raw, "afterChargingAverageEnergy", "sinceCharge", "充电后平均电耗", "kWh/100km", 0.0, 1000.0),
        numericField(raw, "afterChargingAverageSpeed", "sinceCharge", "充电后平均车速", "km/h", 0.0, 500.0),

        numericField(raw, "afterAddOilMileage", "sinceRefuel", "加油后行驶里程", "km", 0.0, 10_000_000.0, grouped = true),
        numericField(raw, "afterAddOilAverageEnergy", "sinceRefuel", "加油后平均能耗", "L/100km", 0.0, 1000.0),
        numericField(raw, "afterAddOilAverageSpeed", "sinceRefuel", "加油后平均车速", "km/h", 0.0, 500.0),

        numericField(raw, "afterEnergyLowVoltageRate", "energyBreakdown", "能量分配·低压", "%", 0.0, 100.0),
        numericField(raw, "afterEnergyOtherRate", "energyBreakdown", "能量分配·其他", "%", 0.0, 100.0),
        numericField(raw, "afterEnergyThermalRate", "energyBreakdown", "能量分配·空调", "%", 0.0, 100.0),
        numericField(raw, "afterEnergyTravelRate", "energyBreakdown", "能量分配·行驶", "%", 0.0, 100.0),

        numericField(raw, "lFrontTyre", "tireBar", "左前胎压", "bar", 0.5, 100.0),
        numericField(raw, "rFrontTyre", "tireBar", "右前胎压", "bar", 0.5, 100.0),
        numericField(raw, "lRearTyre", "tireBar", "左后胎压", "bar", 0.5, 100.0),
        numericField(raw, "rRearTyre", "tireBar", "右后胎压", "bar", 0.5, 100.0),

        numericField(raw, "lFrontTyreTemp", "tireTemp", "左前胎温", "°C", -50.0, 150.0),
        numericField(raw, "rFrontTyreTemp", "tireTemp", "右前胎温", "°C", -50.0, 150.0),
        numericField(raw, "lRearTyreTemp", "tireTemp", "左后胎温", "°C", -50.0, 150.0),
        numericField(raw, "rRearTyreTemp", "tireTemp", "右后胎温", "°C", -50.0, 150.0),

        seatField(raw, "lSeatHeatingState2", "左后座椅加热"),
        seatField(raw, "lSeatVentilateState2", "左后座椅通风"),
        seatField(raw, "mSeatHeatingState2", "中排座椅加热"),
        seatField(raw, "mSeatVentilateState2", "中排座椅通风"),
        seatField(raw, "rSeatHeatingState2", "右后座椅加热"),
        seatField(raw, "rSeatVentilateState2", "右后座椅通风"),

        rawField(raw, "frontLeftWindowState", "pendingBody", "左前车窗", ""),
        rawField(raw, "frontRightWindowState", "pendingBody", "右前车窗", ""),
        rawField(raw, "backLeftWindowState", "pendingBody", "左后车窗", ""),
        rawField(raw, "backRightWindowState", "pendingBody", "右后车窗", ""),
        rawField(raw, "sunshadeOpening", "pendingBody", "遮阳帘开度", "%"),
        rawField(raw, "sunshadeMoveState", "pendingBody", "遮阳帘动作状态", ""),
        rawField(raw, "fWinHeatingState", "pendingBody", "前风挡加热", ""),
        rawField(raw, "rWinHeatingState", "pendingBody", "后风挡加热", ""),
        rawField(raw, "rearviewMirrorHeatingState", "pendingBody", "后视镜加热", ""),
        rawField(raw, "frontTrunkState", "pendingBody", "前备箱", ""),
        rawField(raw, "gloveBoxState", "pendingBody", "手套箱", ""),
        rawField(raw, "trunkLock", "pendingBody", "后备箱锁", ""),
        rawField(raw, "liftgateOperateState", "pendingBody", "尾门动作状态", ""),
        rawField(raw, "carSpoilerState", "pendingBody", "尾翼状态", ""),
        rawField(raw, "engineState", "pendingBody", "发动机", ""),
        rawField(raw, "airPur", "pendingBody", "空气净化", ""),

        rawField(raw, "chargingFlag", "pendingCharging", "充电状态", ""),
        rawField(raw, "chargingGun", "pendingCharging", "充电枪", ""),
        rawField(raw, "chargingGunDc", "pendingCharging", "直流充电枪", ""),
        rawField(raw, "chargingStationCurrent", "pendingCharging", "充电桩电流", "A"),
        rawField(raw, "chargingStationVoltage", "pendingCharging", "充电桩电压", "V"),
        rawField(raw, "bmsState", "pendingCharging", "电池状态", ""),
        rawField(raw, "totalVoltage", "pendingCharging", "总电压", "V"),
        rawField(raw, "totalCurrent", "pendingCharging", "总电流", "A"),
        rawField(raw, "batteryPackInsulation", "pendingCharging", "电池包绝缘电阻", ""),

        rawField(raw, "averageElectricityNew", "pendingEnergy", "平均电耗(原始精度)", "kWh/100km"),
        rawField(raw, "averageFuelRev", "pendingEnergy", "平均油耗(增程)", "L/100km"),
        rawField(raw, "averageFuelRevNew", "pendingEnergy", "平均油耗(增程,原始精度)", "L/100km"),
        rawField(raw, "avgEnergyLoss", "pendingEnergy", "平均能量损耗", "kWh/100km"),
        rawField(raw, "comprehensiveMileage", "pendingEnergy", "综合续航", "km"),
        rawField(raw, "comprehensiveMileageCltc", "pendingEnergy", "综合续航·CLTC", "km"),
        rawField(raw, "comprehensiveMileageWltc", "pendingEnergy", "综合续航·WLTC", "km"),
        rawField(raw, "oilOdometer", "pendingEnergy", "燃油里程", "km"),
        rawField(raw, "electricitymileage", "pendingEnergy", "纯电续航(旧口径)", "km"),
        rawField(raw, "electricitymileageCltc", "pendingEnergy", "纯电续航·CLTC(旧口径)", "km"),
        rawField(raw, "electricitymileageWltc", "pendingEnergy", "纯电续航·WLTC(旧口径)", "km"),
        rawField(raw, "fuelMileage", "pendingEnergy", "燃油续航(旧口径)", "km"),
        rawField(raw, "fuelMileageCltc", "pendingEnergy", "燃油续航·CLTC(旧口径)", "km"),
        rawField(raw, "fuelMileageWltc", "pendingEnergy", "燃油续航·WLTC(旧口径)", "km"),

        rawField(raw, "carExecuteTime", "pendingSystem", "指令执行时间", ""),
        rawField(raw, "carReadyId", "pendingSystem", "车辆就绪ID", ""),
        rawField(raw, "carReadyStatus", "pendingSystem", "车辆就绪状态", ""),
        rawField(raw, "conditionTypeFlag", "pendingSystem", "车况类型标记", ""),
        rawField(raw, "powerOnCountingStatus", "pendingSystem", "上电计时状态", ""),

        rawField(raw, "carAntiTheftState", "pendingSecurity", "防盗状态", ""),
        rawField(raw, "sentinelMode", "pendingSecurity", "哨兵模式", ""),
    )

    private fun seatField(raw: JSONObject, key: String, label: String): TelemetryField = enumField(
        raw = raw,
        key = key,
        group = "rearSeats",
        label = label,
        mappings = mapOf("0" to "关闭", "1" to "一档", "2" to "二档", "3" to "三档"),
    )

    private fun enumField(
        raw: JSONObject,
        key: String,
        group: String,
        label: String,
        mappings: Map<String, String>,
        fallbackToRaw: Boolean = false,
    ): TelemetryField {
        val rawValue = text(raw, key)
        val value = when {
            rawValue == null -> null
            mappings.containsKey(rawValue) -> mappings[rawValue]
            fallbackToRaw -> rawValue
            else -> null
        }
        return TelemetryField(key = key, group = group, label = label, value = value, unit = "")
    }

    private fun numericField(
        raw: JSONObject,
        key: String,
        group: String,
        label: String,
        unit: String,
        min: Double,
        max: Double,
        grouped: Boolean = false,
    ): TelemetryField {
        val value = number(raw, key)
        val textValue = if (value != null && value.isFinite() && value in min..max) {
            if (grouped) groupedNumber(value) else compactNumber(value)
        } else {
            null
        }
        return TelemetryField(key = key, group = group, label = label, value = textValue, unit = unit)
    }

    private fun rawField(
        raw: JSONObject,
        key: String,
        group: String,
        label: String,
        unit: String,
    ): TelemetryField = TelemetryField(
        key = key,
        group = group,
        label = label,
        value = text(raw, key),
        unit = unit,
    )

    private fun groupedNumber(value: Double): String =
        if (value % 1.0 == 0.0) formatNumber(value.toInt()) else compactNumber(value)

    private fun acPowerValue(raw: JSONObject): String? {
        val current = number(raw, "acCurrent")?.takeIf { it.isFinite() && it in 0.0..2000.0 }
        val voltage = number(raw, "acVoltage")?.takeIf { it.isFinite() && it in 0.0..2000.0 }
        if (current != null && voltage != null) {
            val power = if (current <= 0.0 || voltage <= 0.0) 0.0 else current * voltage / 1000.0
            return compactNumber(power)
        }
        return number(raw, "acPower")
            ?.takeIf { it.isFinite() && it in 0.0..1000.0 }
            ?.let { compactNumber(it) }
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

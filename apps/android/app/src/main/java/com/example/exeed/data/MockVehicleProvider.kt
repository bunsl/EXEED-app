package com.example.exeed.data

import com.example.exeed.model.BatteryState
import com.example.exeed.model.ChargingSchedule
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
import java.time.Clock

const val DEMO_VEHICLE_ID = "demo-et5"

class MockVehicleProvider(
    private val clock: Clock = Clock.systemUTC(),
) : VehicleProvider {
    override val name: String = "mock"

    override fun listVehicles(): List<VehicleSummary> = listOf(
        VehicleSummary(
            id = DEMO_VEHICLE_ID,
            vinSuffix = "T5DEMO",
            brand = "EXEED",
            series = "星途 ET5",
            trim = "增程 Max 四驱",
            modelYear = 2026,
            powerType = "EREV",
            nickname = "演示车辆",
            role = "owner",
            online = true,
        ),
    )

    override fun getStatus(vehicleId: String): VehicleStatus {
        require(vehicleId == DEMO_VEHICLE_ID) { "Vehicle was not found." }

        val lastSeenAt = isoSecondsAgo(180)

        return VehicleStatus(
            vehicleId = DEMO_VEHICLE_ID,
            provider = name,
            readOnly = true,
            sample = true,
            online = true,
            lastSeenAt = lastSeenAt,
            updatedAt = isoSecondsAgo(20),
            battery = BatteryState(
                soc = 68,
                rangeEvKm = 202,
                rangeTotalKm = 1180,
                fuelPct = 43,
                sohPct = 97.2,
                cycles = 214,
                auxVoltage12v = 12.6,
                tempC = 26.0,
            ),
            doors = DoorsState(
                locked = true,
                childLock = false,
                frontLeft = "closed",
                frontRight = "closed",
                rearLeft = "closed",
                rearRight = "closed",
                trunk = "closed",
                hood = "closed",
            ),
            windows = WindowsState(
                frontLeft = 0,
                frontRight = 0,
                rearLeft = 0,
                rearRight = 0,
            ),
            sunroof = SunroofState(openPct = 0, shadePct = 0),
            climate = ClimateState(
                on = false,
                targetTempC = 24.0,
                fanLevel = 3,
                mode = "face",
                defrost = false,
                recirculation = true,
                seatHeatDriver = 0,
                seatVentDriver = 0,
                seatHeatPassenger = 0,
                seatVentPassenger = 0,
                wheelHeat = false,
                cabinTempC = 29.0,
                outsideTempC = 24.0,
            ),
            tires = TiresState(
                unit = "kpa",
                fl = 240.0,
                fr = 240.0,
                rl = 240.0,
                rr = 230.0,
                warning = false,
                warningWheel = null,
            ),
            charging = ChargingState(
                plugged = true,
                charging = false,
                powerKw = 0.0,
                limitPct = 90,
                sessionKwh = 18.4,
                remainMinutes = null,
                schedule = ChargingSchedule(
                    enabled = false,
                    startTime = "23:30",
                    repeat = "daily",
                ),
                batteryPreheat = false,
            ),
            location = LocationState(
                lat = 31.0,
                lng = 121.0,
                address = "示例市示例区示例路 1 号",
                parkingSpot = "B2 · A-17",
                updatedAt = lastSeenAt,
            ),
            security = SecurityState(
                sentryOn = false,
                sentrySensitivity = 2,
                geofenceEnabled = false,
                geofenceRadiusM = 500,
                alarmActive = false,
            ),
            capabilities = listOf("status.read", "location.read"),
        )
    }

    private fun isoSecondsAgo(seconds: Long): String =
        clock.instant().minusSeconds(seconds).toString()
}

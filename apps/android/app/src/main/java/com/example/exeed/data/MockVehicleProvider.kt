package com.example.exeed.data

import com.example.exeed.model.BatteryState
import com.example.exeed.model.ChargingSchedule
import com.example.exeed.model.ChargingState
import com.example.exeed.model.ClimateState
import com.example.exeed.model.DoorsState
import com.example.exeed.model.LocationState
import com.example.exeed.model.SecurityState
import com.example.exeed.model.SunroofState
import com.example.exeed.model.TelemetryField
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
            reportedAt = isoSecondsAgo(95),
            telemetry = demoTelemetry(),
        )
    }

    private fun demoTelemetry(): List<TelemetryField> = listOf(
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
        demo("frontLeftWindowState", "pendingBody", "左前车窗", "0", ""),
        demo("frontRightWindowState", "pendingBody", "右前车窗", "0", ""),
        demo("backLeftWindowState", "pendingBody", "左后车窗", "0", ""),
        demo("backRightWindowState", "pendingBody", "右后车窗", "0", ""),
        demo("sunshadeOpening", "pendingBody", "遮阳帘开度", "0", "%"),
        demo("sunshadeMoveState", "pendingBody", "遮阳帘动作状态", "0", ""),
        demo("fWinHeatingState", "pendingBody", "前风挡加热", "0", ""),
        demo("rWinHeatingState", "pendingBody", "后风挡加热", "0", ""),
        demo("rearviewMirrorHeatingState", "pendingBody", "后视镜加热", "0", ""),
        demo("frontTrunkState", "pendingBody", "前备箱", "0", ""),
        demo("gloveBoxState", "pendingBody", "手套箱", "0", ""),
        demo("trunkLock", "pendingBody", "后备箱锁", "0", ""),
        demo("liftgateOperateState", "pendingBody", "尾门动作状态", "0", ""),
        demo("carSpoilerState", "pendingBody", "尾翼状态", "0", ""),
        demo("engineState", "pendingBody", "发动机", "0", ""),
        demo("airPur", "pendingBody", "空气净化", "0", ""),
        demo("chargingFlag", "pendingCharging", "充电状态", "0", ""),
        demo("chargingGun", "pendingCharging", "充电枪", "1", ""),
        demo("chargingGunDc", "pendingCharging", "直流充电枪", "0", ""),
        demo("chargingStationCurrent", "pendingCharging", "充电桩电流", "0", "A"),
        demo("chargingStationVoltage", "pendingCharging", "充电桩电压", "0", "V"),
        demo("bmsState", "pendingCharging", "电池状态", "0", ""),
        demo("totalVoltage", "pendingCharging", "总电压", "398.4", "V"),
        demo("totalCurrent", "pendingCharging", "总电流", "12.6", "A"),
        demo("batteryPackInsulation", "pendingCharging", "电池包绝缘电阻", "0", ""),
        demo("averageElectricityNew", "pendingEnergy", "平均电耗(原始精度)", "16.82", "kWh/100km"),
        demo("averageFuelRev", "pendingEnergy", "平均油耗(增程)", "6.4", "L/100km"),
        demo("averageFuelRevNew", "pendingEnergy", "平均油耗(增程,原始精度)", "6.38", "L/100km"),
        demo("avgEnergyLoss", "pendingEnergy", "平均能量损耗", "0.8", "kWh/100km"),
        demo("comprehensiveMileage", "pendingEnergy", "综合续航", "1180", "km"),
        demo("comprehensiveMileageCltc", "pendingEnergy", "综合续航·CLTC", "1230", "km"),
        demo("comprehensiveMileageWltc", "pendingEnergy", "综合续航·WLTC", "1105", "km"),
        demo("oilOdometer", "pendingEnergy", "燃油里程", "2100", "km"),
        demo("electricitymileage", "pendingEnergy", "纯电续航(旧口径)", "202", "km"),
        demo("electricitymileageCltc", "pendingEnergy", "纯电续航·CLTC(旧口径)", "210", "km"),
        demo("electricitymileageWltc", "pendingEnergy", "纯电续航·WLTC(旧口径)", "175", "km"),
        demo("fuelMileage", "pendingEnergy", "燃油续航(旧口径)", "978", "km"),
        demo("fuelMileageCltc", "pendingEnergy", "燃油续航·CLTC(旧口径)", "1020", "km"),
        demo("fuelMileageWltc", "pendingEnergy", "燃油续航·WLTC(旧口径)", "890", "km"),
        demo("carExecuteTime", "pendingSystem", "指令执行时间", "0", ""),
        demo("carReadyId", "pendingSystem", "车辆就绪ID", "0", ""),
        demo("carReadyStatus", "pendingSystem", "车辆就绪状态", "0", ""),
        demo("conditionTypeFlag", "pendingSystem", "车况类型标记", "0", ""),
        demo("powerOnCountingStatus", "pendingSystem", "上电计时状态", "0", ""),
        demo("carAntiTheftState", "pendingSecurity", "防盗状态", "0", ""),
        demo("sentinelMode", "pendingSecurity", "哨兵模式", "0", ""),
    )

    private fun demo(key: String, group: String, label: String, value: String, unit: String): TelemetryField =
        TelemetryField(key = key, group = group, label = label, value = value, unit = unit)

    private fun isoSecondsAgo(seconds: Long): String =
        clock.instant().minusSeconds(seconds).toString()
}

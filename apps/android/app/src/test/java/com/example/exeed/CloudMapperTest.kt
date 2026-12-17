package com.example.exeed

import com.example.exeed.data.CloudMapper
import com.example.exeed.protocol.CloudSnapshot
import com.example.exeed.protocol.CloudVehicleRecord
import java.time.Instant
import java.time.ZoneId
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class CloudMapperTest {
    private val responses = JSONObject(
        checkNotNull(javaClass.classLoader?.getResourceAsStream("fixtures/cloud-responses.json"))
            .use { it.readBytes().toString(Charsets.UTF_8) },
    )
    private val statusJson = JSONObject(responses.getJSONObject("tspStatus").getString("data"))
    private val updatedAt = Instant.parse("2026-12-16T05:00:00Z")
    private val zone = ZoneId.of("Asia/Shanghai")

    @Test
    fun mapsOnlyConfirmedFieldsIntoTemplateModel() {
        val status = mapped(statusJson)

        assertEquals("cloud", status.provider)
        assertFalse(status.sample)
        assertTrue(status.readOnly)
        assertEquals(true, status.online)
        assertEquals("2026-12-06T14:23:38Z", status.lastSeenAt)
        assertEquals(updatedAt.toString(), status.updatedAt)

        assertEquals(71, status.battery.soc)
        assertEquals(135, status.battery.rangeEvKm)
        assertEquals(772, status.battery.rangeTotalKm)
        assertEquals(53, status.battery.fuelPct)
        assertNull(status.battery.sohPct)
        assertNull(status.battery.cycles)
        assertNull(status.battery.auxVoltage12v)

        assertEquals(true, status.doors.locked)
        assertEquals("closed", status.doors.frontLeft)
        assertEquals("closed", status.doors.rearLeft)
        assertEquals("closed", status.doors.trunk)
        assertNull(status.doors.childLock)

        // The raw fixture contains frontLeftWindowState=1, which is still unconfirmed.
        assertNull(status.windows.frontLeft)
        assertNull(status.sunroof.openPct)

        assertEquals(true, status.climate.on)
        assertEquals(22.0, status.climate.targetTempC!!, 0.001)
        assertEquals(15.5, status.climate.cabinTempC!!, 0.001)
        assertNull(status.climate.outsideTempC)
        assertEquals(1, status.climate.seatHeatDriver)
        assertEquals(0, status.climate.seatVentDriver)
        assertEquals(0, status.climate.seatHeatPassenger)
        assertEquals(true, status.climate.wheelHeat)
        assertNull(status.climate.fanLevel)

        assertEquals("kpa", status.tires.unit)
        assertEquals(235.0, status.tires.fl!!, 0.001)
        assertEquals(232.0, status.tires.fr!!, 0.001)
        assertEquals(235.0, status.tires.rl!!, 0.001)
        assertEquals(229.0, status.tires.rr!!, 0.001)
        assertEquals(false, status.tires.warning)

        // chargingGun and chargingFlag are unconfirmed; do not expose them as truth.
        assertNull(status.charging.plugged)
        assertNull(status.charging.charging)
        assertNull(status.charging.powerKw)
        assertEquals(0, status.charging.remainMinutes)

        assertEquals(12.3456, status.location.lat!!, 0.0001)
        assertEquals(78.9012, status.location.lng!!, 0.0001)
        assertNull(status.location.address)
        assertEquals(status.lastSeenAt, status.location.updatedAt)
        assertNull(status.security.sentryOn)

        // The fixture sets frontLeftWindowState=1 and chargingFlag=3; neither is mapped.
        assertEquals(listOf("status.read", "location.read"), status.capabilities)
    }

    @Test
    fun reportsTireWarningFromConfirmedFlags() {
        val raw = JSONObject(statusJson.toString()).put("lFrontTyreCall", "1")
        val status = mapped(raw)

        assertEquals(true, status.tires.warning)
        assertEquals("FL", status.tires.warningWheel)
    }

    @Test
    fun leavesInvalidOrMissingValuesEmpty() {
        val raw = JSONObject(
            """{"online":"9","lat":"0","lon":"0","doorLock":"2","leftFrontTyrekPa":"0","systemDatetime":"bad"}""",
        )
        val status = mapped(raw)

        assertNull(status.online)
        assertNull(status.lastSeenAt)
        assertNull(status.doors.locked)
        assertNull(status.tires.fl)
        assertNull(status.location.lat)
        assertNull(status.location.updatedAt)
        assertEquals(listOf("status.read"), status.capabilities)
    }

    @Test
    fun mapsVehicleSummaryWithoutExposingTheFullVin() {
        val vin = "LSAMPLE0000000001"
        val record = CloudVehicleRecord(vin, JSONObject("""{"modelName":"Synthetic Model"}"""))

        val summary = CloudMapper.toVehicleSummary(record)

        assertEquals("000001", summary.vinSuffix)
        assertEquals("EXEED", summary.brand)
        assertTrue(summary.id.startsWith("vin-"))
        assertFalse(summary.id.contains(vin))
        assertEquals(summary.id, CloudMapper.toVehicleSummary(record).id)
        assertNull(summary.series)
        assertNull(summary.online)
    }

    @Test
    fun mapsConfirmedExtendedFieldsWithoutExposingTheFullVin() {
        val raw = JSONObject(
            """
            {
              "time":"2026-12-06 22:23:38",
              "vin":"LSAMPLE0000000001",
              "odometer":"28540",
              "gearState":"13",
              "speedCar":"42",
              "hVoltageState":"1",
              "electricityCall":"0",
              "chargingCoverState":"1",
              "acCurrent":"16",
              "acVoltage":"220",
              "averageElectricity":"16.8",
              "averageFuel":"6.4",
              "afterChargingMileage":"186",
              "afterChargingAverageEnergy":"15.9",
              "afterChargingAverageSpeed":"38",
              "afterAddOilMileage":"642",
              "afterAddOilAverageEnergy":"6.8",
              "afterAddOilAverageSpeed":"55",
              "afterEnergyLowVoltageRate":"8",
              "afterEnergyOtherRate":"5",
              "afterEnergyThermalRate":"18",
              "afterEnergyTravelRate":"69",
              "lFrontTyre":"2.4",
              "rFrontTyre":"2.4",
              "lRearTyre":"2.4",
              "rRearTyre":"2.3",
              "lFrontTyreTemp":"31",
              "rFrontTyreTemp":"32",
              "lRearTyreTemp":"30",
              "rRearTyreTemp":"31",
              "lSeatHeatingState2":"0",
              "lSeatVentilateState2":"1",
              "mSeatHeatingState2":"2",
              "mSeatVentilateState2":"3",
              "rSeatHeatingState2":"1",
              "rSeatVentilateState2":"0",
              "vcuFuelMileage":"978",
              "vcuElectricitymileageCltc":"210",
              "vcuElectricitymileageWltc":"175",
              "vcuFuelMileageCltc":"1020",
              "vcuFuelMileageWltc":"890"
            }
            """,
        )

        val status = mapped(raw)
        val fields = status.telemetry.associateBy { it.key }

        assertEquals(86, status.telemetry.size)
        assertEquals("2026-12-06T14:23:38Z", status.reportedAt)
        assertEquals("28,540", fields.getValue("odometer").value)
        assertEquals("D", fields.getValue("gearState").value)
        assertEquals("接通", fields.getValue("hVoltageState").value)
        assertEquals("打开", fields.getValue("chargingCoverState").value)
        assertEquals("3.5", fields.getValue("acPower").value)
        assertEquals("978", fields.getValue("vcuFuelMileage").value)
        assertEquals("978", status.telemetry.first { it.group == "range" }.value)
        assertEquals(86, status.telemetry.map { it.key }.distinct().size)
        assertEquals("一档", fields.getValue("lSeatVentilateState2").value)
        assertEquals("二档", fields.getValue("mSeatHeatingState2").value)
        assertEquals("三档", fields.getValue("mSeatVentilateState2").value)
        assertFalse(fields.containsKey("vin"))
    }

    @Test
    fun mapsUnconfirmedFieldsAsRawPendingValues() {
        val raw = JSONObject(
            """
            {
              "frontLeftWindowState":"1",
              "chargingFlag":"3",
              "totalVoltage":"398.4",
              "comprehensiveMileage":"1200",
              "carReadyStatus":"2",
              "sentinelMode":"1",
              "vin":"LSAMPLE0000000001"
            }
            """,
        )

        val status = mapped(raw)
        val fields = status.telemetry.associateBy { it.key }
        val pending = status.telemetry.filter { it.group.startsWith("pending") }

        assertEquals(86, status.telemetry.size)
        assertEquals(46, pending.size)
        assertEquals("1", fields.getValue("frontLeftWindowState").value)
        assertEquals("3", fields.getValue("chargingFlag").value)
        assertEquals("398.4", fields.getValue("totalVoltage").value)
        assertEquals("1200", fields.getValue("comprehensiveMileage").value)
        assertEquals("2", fields.getValue("carReadyStatus").value)
        assertEquals("1", fields.getValue("sentinelMode").value)
        assertEquals(5, pending.map { it.group }.distinct().size)
    }

    private fun mapped(raw: JSONObject) = CloudMapper.toStatus(
        snapshot = CloudSnapshot(raw),
        vehicleId = "vin-test",
        updatedAt = updatedAt,
        rawTimeZone = zone,
    )
}

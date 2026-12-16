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

    private fun mapped(raw: JSONObject) = CloudMapper.toStatus(
        snapshot = CloudSnapshot(raw),
        vehicleId = "vin-test",
        updatedAt = updatedAt,
        rawTimeZone = zone,
    )
}

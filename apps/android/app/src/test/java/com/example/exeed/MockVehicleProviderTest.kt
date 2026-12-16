package com.example.exeed

import com.example.exeed.data.DEMO_VEHICLE_ID
import com.example.exeed.data.MockVehicleProvider
import java.time.Clock
import java.time.Instant
import java.time.ZoneOffset
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class MockVehicleProviderTest {
    private val clock = Clock.fixed(Instant.parse("2026-12-16T05:00:00Z"), ZoneOffset.UTC)
    private val provider = MockVehicleProvider(clock)

    @Test
    fun demoStatusMatchesSharedContract() {
        val status = provider.getStatus(DEMO_VEHICLE_ID)

        assertEquals(68, status.battery.soc)
        assertEquals(1180, status.battery.rangeTotalKm)
        assertEquals(43, status.battery.fuelPct)
        assertEquals(true, status.doors.locked)
        assertEquals(true, status.charging.plugged)
        assertEquals(false, status.charging.charging)
        assertTrue(status.readOnly)
        assertTrue(status.sample)
        assertEquals(listOf("status.read", "location.read"), status.capabilities)
    }

    @Test
    fun timestampsDeriveFromInjectedClock() {
        val status = provider.getStatus(DEMO_VEHICLE_ID)

        assertEquals("2026-12-16T04:57:00Z", status.lastSeenAt)
        assertEquals("2026-12-16T04:59:40Z", status.updatedAt)
        assertEquals(status.lastSeenAt, status.location.updatedAt)
    }

    @Test(expected = IllegalArgumentException::class)
    fun unknownVehicleIsRejected() {
        provider.getStatus("missing-vehicle")
    }
}

package com.example.exeed

import com.example.exeed.data.ExeedCloudVehicleProvider
import com.example.exeed.protocol.ExeedCloudClient
import com.example.exeed.protocol.ExeedProtocolConfig
import com.example.exeed.protocol.ProtocolErrorKind
import com.example.exeed.protocol.ProtocolEnvironment
import com.example.exeed.protocol.ProtocolException
import com.example.exeed.protocol.ProtocolRequest
import com.example.exeed.protocol.ProtocolResponse
import com.example.exeed.protocol.ProtocolTransport
import java.time.Instant
import java.time.ZoneId
import kotlinx.coroutines.runBlocking
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Test

class ExeedCloudVehicleProviderTest {
    private val responses = JSONObject(
        checkNotNull(javaClass.classLoader?.getResourceAsStream("fixtures/cloud-responses.json"))
            .use { it.readBytes().toString(Charsets.UTF_8) },
    )
    private val config = ExeedProtocolConfig(
        eappAppId = "test-eapp-app",
        eappSecret = "test-eapp-secret",
        tspAppId = "test-tsp-app",
        tspSecret = "test-tsp-secret",
        eappBaseUrl = "https://eapp.test",
        tspBaseUrl = "https://tsp.test",
    )
    private val updatedAt = Instant.parse("2026-12-16T05:00:00Z")

    @Test
    fun listsVehiclesAndMapsStatusThroughSdkSession() = runBlocking {
        val transport = RoutingTransport()
        val provider = provider(transport)

        val vehicles = provider.listVehicles()
        val status = provider.getStatus(vehicles.first().id)

        assertEquals(listOf("000001", "000002"), vehicles.map { it.vinSuffix })
        assertTrue(vehicles.first().id.startsWith("vin-"))
        assertNull(vehicles.first().series)
        assertEquals("cloud", status.provider)
        assertEquals(71, status.battery.soc)
        assertEquals(772, status.battery.rangeTotalKm)
        assertEquals(vehicles.first().id, status.vehicleId)
        assertEquals(updatedAt.toString(), status.updatedAt)
        assertEquals("2026-12-06T14:23:38Z", status.lastSeenAt)
        assertEquals(1, transport.sdkRefreshCount)
        assertEquals(1, transport.statusCount)

        val sdkBody = JSONObject(responses.getJSONObject("eappSdkRefresh").getString("body"))
        val lastTsp = transport.requests.last { it.url.endsWith(ExeedCloudClient.PATH_TSP_STATUS) }
        assertEquals(sdkBody.getString("sdk_token"), lastTsp.headers["access_token"])
        assertEquals("test-user", lastTsp.headers["userId"])
    }

    @Test
    fun reusesSessionUntilItEntersRefreshWindow() = runBlocking {
        var now = 1_796_500_000L
        val transport = RoutingTransport()
        val provider = provider(transport, nowEpochSeconds = { now })
        val vehicles = provider.listVehicles()

        provider.getStatus(vehicles.first().id)
        provider.getStatus(vehicles.first().id)
        assertEquals(1, transport.sdkRefreshCount)
        assertEquals(2, transport.statusCount)

        now = 1_796_596_500L
        provider.getStatus(vehicles.first().id)
        assertEquals(2, transport.sdkRefreshCount)
        assertEquals(3, transport.statusCount)
    }

    @Test
    fun retriesOnceAfterTspAuthFailure() = runBlocking {
        val transport = RoutingTransport(statusAuthFailuresRemaining = 1)
        val provider = provider(transport)
        val vehicles = provider.listVehicles()

        val status = provider.getStatus(vehicles.first().id)

        assertEquals(71, status.battery.soc)
        assertEquals(2, transport.sdkRefreshCount)
        assertEquals(2, transport.statusCount)
    }

    @Test
    fun doesNotRetryTspApiFailure() {
        val transport = RoutingTransport(statusErrorFixture = responses.getJSONObject("tspApiError"))
        val provider = provider(transport)

        assertThrows(ProtocolException::class.java) {
            runBlocking {
                val vehicles = provider.listVehicles()
                provider.getStatus(vehicles.first().id)
            }
        }.also { error ->
            assertEquals(ProtocolErrorKind.API, error.kind)
            assertEquals("500", error.code)
        }
        assertEquals(1, transport.sdkRefreshCount)
        assertEquals(1, transport.statusCount)
    }

    @Test
    fun rejectsUnknownVehicleBeforeCallingNetwork() {
        val transport = RoutingTransport()
        val provider = provider(transport)

        assertThrows(IllegalArgumentException::class.java) {
            runBlocking { provider.getStatus("missing") }
        }
        assertEquals(0, transport.statusCount)
    }

    private fun provider(
        transport: ProtocolTransport,
        nowEpochSeconds: () -> Long = { 1_796_500_000L },
    ): ExeedCloudVehicleProvider {
        val client = ExeedCloudClient(config, transport, FakeEnvironment())
        return ExeedCloudVehicleProvider(
            eappToken = "test-eapp-token",
            client = client,
            nowEpochSeconds = nowEpochSeconds,
            nowInstant = { updatedAt },
            rawTimeZone = ZoneId.of("Asia/Shanghai"),
        )
    }

    private inner class RoutingTransport(
        var statusAuthFailuresRemaining: Int = 0,
        val statusErrorFixture: JSONObject? = null,
    ) : ProtocolTransport {
        val requests = mutableListOf<ProtocolRequest>()
        var sdkRefreshCount = 0
        var statusCount = 0

        override fun send(request: ProtocolRequest): ProtocolResponse {
            requests += request
            return when {
                request.url.endsWith(ExeedCloudClient.PATH_VEH_LIST) ->
                    ok(responses.getJSONObject("eappVehicleList"))

                request.url.endsWith(ExeedCloudClient.PATH_SDK_REFRESH) -> {
                    sdkRefreshCount++
                    ok(responses.getJSONObject("eappSdkRefresh"))
                }

                request.url.endsWith(ExeedCloudClient.PATH_TSP_STATUS) -> {
                    statusCount++
                    if (statusAuthFailuresRemaining > 0) {
                        statusAuthFailuresRemaining--
                        ok(responses.getJSONObject("tspAuthError"))
                    } else if (statusErrorFixture != null) {
                        ok(statusErrorFixture)
                    } else {
                        ok(responses.getJSONObject("tspStatus"))
                    }
                }

                else -> error("Unexpected request URL: ${request.url}")
            }
        }

        private fun ok(fixture: JSONObject): ProtocolResponse =
            ProtocolResponse(200, fixture.toString())
    }

    private class FakeEnvironment : ProtocolEnvironment {
        override fun eappTimestamp(): String = "20261216123001234"

        override fun eappTransactionId(appId: String): String =
            "test-eapp-app202612161230010000001"

        override fun randomHex(byteCount: Int): String = "0123456789abcdef0123456789abcdef"

        override fun randomAlphanumeric(length: Int): String =
            "0123456789abcdef0123456789abcdef"

        override fun nowMillis(): Long = 1_796_500_000_000L
    }
}

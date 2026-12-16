package com.example.exeed

import com.example.exeed.protocol.CloudSnapshot
import com.example.exeed.protocol.ExeedCloudClient
import com.example.exeed.protocol.ExeedProtocolConfig
import com.example.exeed.protocol.ProtocolEnvironment
import com.example.exeed.protocol.ProtocolErrorKind
import com.example.exeed.protocol.ProtocolException
import com.example.exeed.protocol.ProtocolRequest
import com.example.exeed.protocol.ProtocolResponse
import com.example.exeed.protocol.ProtocolTransport
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertThrows
import org.junit.Test

class ExeedCloudClientTest {
    private val requestVectors = JSONObject(readResource("vectors/request-vectors.json"))
    private val responses = JSONObject(readResource("fixtures/cloud-responses.json"))
    private val eappVector = requestVectors.getJSONArray("eapp").getJSONObject(0)
    private val tspVector = requestVectors.getJSONArray("tsp").getJSONObject(0)
    private val config = ExeedProtocolConfig(
        eappAppId = "test-eapp-app",
        eappSecret = "test-eapp-secret",
        tspAppId = "test-tsp-app",
        tspSecret = "test-tsp-secret",
        eappBaseUrl = "https://eapp.test",
        tspBaseUrl = "https://tsp.test",
    )

    @Test
    fun fetchVehiclesBuildsTheSignedRequestFromSharedVector() {
        val transport = FakeTransport(ok(responses.getJSONObject("eappVehicleList")))
        val environment = FakeEnvironment(
            timestamp = eappVector.getString("timestamp"),
            transactionId = eappVector.getString("transactionId"),
            hex = eappVector.getString("randomstr"),
        )
        val client = ExeedCloudClient(config, transport, environment)

        val vehicles = client.fetchVehicles(eappVector.getString("eappToken"))

        assertEquals(listOf("LSAMPLE0000000001", "LSAMPLE0000000002"), vehicles.map { it.vin })
        val request = requireNotNull(transport.lastRequest)
        assertEquals("POST", request.method)
        assertEquals("https://eapp.test/user/app/user/v1/veh/list", request.url)

        val expectedHeaders = eappVector.getJSONObject("expectedHeaders")
        for (key in expectedHeaders.keys()) {
            assertEquals(expectedHeaders.getString(key), request.headers[key])
        }
        assertBodyMatches(request, eappVector.getJSONObject("expectedBody"))
    }

    @Test
    fun fetchVehiclesAcceptsObjectEnvelopeAndCodeField() {
        val transport = FakeTransport(ok(responses.getJSONObject("eappVehicleListObject")))
        val client = ExeedCloudClient(config, transport, FakeEnvironment())

        val vehicles = client.fetchVehicles("test-eapp-token")

        assertEquals("LSAMPLE0000000001", vehicles.single().vin)
    }

    @Test
    fun refreshSdkSessionParsesTokenMetadataAndExpiry() {
        val transport = FakeTransport(ok(responses.getJSONObject("eappSdkRefresh")))
        val client = ExeedCloudClient(config, transport, FakeEnvironment())

        val session = client.refreshSdkSession("test-eapp-token")

        val fixture = responses.getJSONObject("eappSdkRefresh")
        val body = JSONObject(fixture.getString("body"))
        assertEquals(body.getString("sdk_token"), session.sdkToken)
        assertEquals(body.getString("sdk_refresh_token"), session.sdkRefreshToken)
        assertEquals("test-user", session.userId)
        assertEquals("13800000000", session.telephone)
        assertEquals("test-ntsp-user", session.ntspUserId)
        assertEquals(fixture.getLong("expectedSdkExp"), session.expiresAtEpochSeconds)
    }

    @Test
    fun fetchStatusBuildsTspRequestFromSharedVector() {
        val transport = FakeTransport(ok(responses.getJSONObject("tspStatus")))
        val environment = FakeEnvironment(
            hex = tspVector.getString("nonce"),
            alphanumeric = tspVector.getString("requestId"),
            nowMillis = tspVector.getString("timestamp").toLong(),
        )
        val client = ExeedCloudClient(config, transport, environment)

        val snapshot: CloudSnapshot = client.fetchStatus(
            vin = tspVector.getString("vin"),
            userId = tspVector.getString("userId"),
            sdkToken = tspVector.getString("accessToken"),
        )

        assertEquals("71", snapshot.raw.getString("electricitySurplus"))
        assertEquals("1", snapshot.raw.getString("online"))
        val request = requireNotNull(transport.lastRequest)
        assertEquals("https://tsp.test/eAppData/vehicleRealtimeData/getVehicleConditionData", request.url)
        val expectedHeaders = tspVector.getJSONObject("expectedHeaders")
        for (key in expectedHeaders.keys()) {
            assertEquals(expectedHeaders.getString(key), request.headers[key])
        }
        assertBodyMatches(request, tspVector.getJSONObject("expectedBody"))
    }

    @Test
    fun tspStatusAcceptsInlineObjectData() {
        val transport = FakeTransport(ok(responses.getJSONObject("tspObjectData")))
        val client = ExeedCloudClient(config, transport, FakeEnvironment())

        val snapshot = client.fetchStatus("LSAMPLE0000000001", "test-user", "test-sdk-token")

        assertEquals("0", snapshot.raw.getString("online"))
    }

    @Test
    fun mapsAuthenticationApiAndInvalidResponseFailures() {
        val authClient = ExeedCloudClient(
            config,
            FakeTransport(ok(responses.getJSONObject("eappAuthError"))),
            FakeEnvironment(),
        )
        val auth = assertThrows(ProtocolException::class.java) {
            authClient.fetchVehicles("test-eapp-token")
        }
        assertEquals(ProtocolErrorKind.AUTH, auth.kind)
        assertEquals("401", auth.code)

        val apiClient = ExeedCloudClient(
            config,
            FakeTransport(ok(responses.getJSONObject("eappApiError"))),
            FakeEnvironment(),
        )
        val api = assertThrows(ProtocolException::class.java) {
            apiClient.fetchVehicles("test-eapp-token")
        }
        assertEquals(ProtocolErrorKind.API, api.kind)
        assertEquals("500", api.code)

        val invalidClient = ExeedCloudClient(
            config,
            FakeTransport(ok(responses.getJSONObject("eappInvalidBody"))),
            FakeEnvironment(),
        )
        val invalid = assertThrows(ProtocolException::class.java) {
            invalidClient.fetchVehicles("test-eapp-token")
        }
        assertEquals(ProtocolErrorKind.INVALID_RESPONSE, invalid.kind)

        val tspAuthClient = ExeedCloudClient(
            config,
            FakeTransport(ok(responses.getJSONObject("tspAuthError"))),
            FakeEnvironment(),
        )
        val tspAuth = assertThrows(ProtocolException::class.java) {
            tspAuthClient.fetchStatus("LSAMPLE0000000001", "test-user", "test-sdk-token")
        }
        assertEquals(ProtocolErrorKind.AUTH, tspAuth.kind)
        assertEquals("999", tspAuth.code)
    }

    @Test
    fun rejectsMissingTokenMissingConfigurationAndHttpErrors() {
        val transport = FakeTransport(ProtocolResponse(200, "{}"))
        val client = ExeedCloudClient(config, transport, FakeEnvironment())
        val missingEappToken = assertThrows(ProtocolException::class.java) {
            client.fetchVehicles("   ")
        }
        assertEquals(ProtocolErrorKind.AUTH, missingEappToken.kind)
        assertEquals("missing_eapp_token", missingEappToken.code)

        val missingSdkToken = assertThrows(ProtocolException::class.java) {
            client.fetchStatus("LSAMPLE0000000001", "test-user", "")
        }
        assertEquals(ProtocolErrorKind.AUTH, missingSdkToken.kind)
        assertEquals("missing_sdk_token", missingSdkToken.code)

        val incomplete = ExeedCloudClient(
            config.copy(eappSecret = ""),
            transport,
            FakeEnvironment(),
        )
        val configError = assertThrows(ProtocolException::class.java) {
            incomplete.fetchVehicles("test-eapp-token")
        }
        assertEquals(ProtocolErrorKind.CONFIGURATION, configError.kind)

        val httpClient = ExeedCloudClient(
            config,
            FakeTransport(ProtocolResponse(502, "<html>bad gateway</html>")),
            FakeEnvironment(),
        )
        val http = assertThrows(ProtocolException::class.java) {
            httpClient.fetchVehicles("test-eapp-token")
        }
        assertEquals(ProtocolErrorKind.HTTP, http.kind)
        assertEquals("502", http.code)
    }

    private fun ok(response: JSONObject): ProtocolResponse = ProtocolResponse(200, response.toString())

    private fun assertBodyMatches(request: ProtocolRequest, expected: JSONObject) {
        val body = JSONObject(requireNotNull(request.body))
        assertEquals(expected.keySet(), body.keySet())
        for (key in expected.keys()) {
            assertEquals(expected.getString(key), body.getString(key))
        }
    }

    private class FakeTransport(private val response: ProtocolResponse) : ProtocolTransport {
        var lastRequest: ProtocolRequest? = null

        override fun send(request: ProtocolRequest): ProtocolResponse {
            lastRequest = request
            return response
        }
    }

    private class FakeEnvironment(
        private val timestamp: String = "20261216123001234",
        private val transactionId: String = "test-eapp-app202612161230010000001",
        private val hex: String = "0123456789abcdef0123456789abcdef",
        private val alphanumeric: String = "0123456789abcdef0123456789abcdef",
        private val nowMillis: Long = 1796500000000L,
    ) : ProtocolEnvironment {
        override fun eappTimestamp(): String = timestamp

        override fun eappTransactionId(appId: String): String = transactionId

        override fun randomHex(byteCount: Int): String = hex

        override fun randomAlphanumeric(length: Int): String = alphanumeric

        override fun nowMillis(): Long = nowMillis
    }

    private companion object {
        fun readResource(path: String): String {
            val stream = checkNotNull(
                ExeedCloudClientTest::class.java.classLoader?.getResourceAsStream(path),
            ) { "Missing shared fixture resource: $path" }
            return stream.use { it.readBytes().toString(Charsets.UTF_8) }
        }
    }
}

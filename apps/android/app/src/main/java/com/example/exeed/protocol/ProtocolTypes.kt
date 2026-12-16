package com.example.exeed.protocol

import org.json.JSONObject

/**
 * App-level protocol configuration. The app id and secret are not user
 * credentials; in a product build they are injected from release configuration
 * rather than committed here.
 */
data class ExeedProtocolConfig(
    val eappAppId: String,
    val eappSecret: String,
    val tspAppId: String,
    val tspSecret: String,
    val eappBaseUrl: String = "https://eapp-gw.lionaitech.com",
    val tspBaseUrl: String = "https://cloudrivechery.mychery.com",
    val eappAppVersion: String = "2.1.1",
    val eappSource: String = "EXEED",
    val eappTerminalType: String = "android",
    val eappEnterpriseIdentity: String = "1",
    val tspVersion: String = "0100",
)

data class ProtocolRequest(
    val method: String,
    val url: String,
    val headers: Map<String, String>,
    val body: String?,
)

data class ProtocolResponse(
    val statusCode: Int,
    val body: String,
)

interface ProtocolTransport {
    fun send(request: ProtocolRequest): ProtocolResponse
}

/**
 * Time and random sources are injected so request construction can be tested
 * against shared vectors without waiting or mocking global APIs.
 */
interface ProtocolEnvironment {
    fun eappTimestamp(): String

    fun eappTransactionId(appId: String): String

    fun randomHex(byteCount: Int): String

    fun randomAlphanumeric(length: Int): String

    fun nowMillis(): Long
}

enum class ProtocolErrorKind {
    CONFIGURATION,
    AUTH,
    API,
    HTTP,
    INVALID_RESPONSE,
}

class ProtocolException(
    val kind: ProtocolErrorKind,
    val code: String?,
    message: String,
) : Exception(message)

data class SdkSession(
    val sdkToken: String,
    val sdkRefreshToken: String?,
    val userId: String,
    val telephone: String?,
    val ntspUserId: String?,
    val expiresAtEpochSeconds: Long?,
)

data class CloudVehicleRecord(
    val vin: String,
    val raw: JSONObject,
)

data class CloudSnapshot(
    val raw: JSONObject,
)

package com.example.exeed.protocol

import org.json.JSONArray
import org.json.JSONException
import org.json.JSONObject

/**
 * Transport-agnostic read-only client for the eApp gateway and NTSP/TSP
 * realtime-status endpoint. It never performs write operations.
 */
class ExeedCloudClient(
    private val config: ExeedProtocolConfig,
    private val transport: ProtocolTransport,
    private val environment: ProtocolEnvironment = SystemProtocolEnvironment(),
) {
    fun fetchVehicles(eappToken: String): List<CloudVehicleRecord> {
        val body = eappCall(eappToken, PATH_VEH_LIST, "{}")
        val list = when (body) {
            is JSONArray -> body
            is JSONObject -> body.optJSONArray("vehList") ?: JSONArray()
            else -> throw invalidResponse("eApp vehicle list body is missing")
        }

        val records = mutableListOf<CloudVehicleRecord>()
        for (index in 0 until list.length()) {
            val item = list.optJSONObject(index) ?: continue
            val vin = valueAsString(rawValue(item, "vin"))
                ?: valueAsString(rawValue(item, "VIN"))
                ?: continue
            records += CloudVehicleRecord(vin, item)
        }
        return records
    }

    fun refreshSdkSession(eappToken: String): SdkSession {
        val body = eappCall(eappToken, PATH_SDK_REFRESH, "{}")
        val payload = body as? JSONObject ?: throw invalidResponse("SDK refresh body is missing")
        val sdkToken = valueAsString(rawValue(payload, "sdk_token"))
            ?: throw invalidResponse("sdk_token is missing")
        return SdkSession(
            sdkToken = sdkToken,
            sdkRefreshToken = valueAsString(rawValue(payload, "sdk_refresh_token")),
            userId = valueAsString(rawValue(payload, "userId")).orEmpty(),
            telephone = valueAsString(rawValue(payload, "telephone")),
            ntspUserId = valueAsString(rawValue(payload, "ntspUserId")),
            expiresAtEpochSeconds = TokenTools.jwtExpiryEpochSeconds(sdkToken),
        )
    }

    fun fetchStatus(vin: String, userId: String, sdkToken: String): CloudSnapshot {
        validateTspConfig()
        val accessToken = TokenTools.normalizeToken(sdkToken)
        if (accessToken.isEmpty()) {
            throw authError("missing_sdk_token", "sdk_token is missing")
        }

        val data = JSONObject().put("vin", vin).toString()
        val timestamp = environment.nowMillis().toString()
        val nonce = environment.randomHex(16)
        val requestId = environment.randomAlphanumeric(32)
        val sign = ExeedSigning.tspSign(
            appId = config.tspAppId,
            data = data,
            requestId = requestId,
            version = config.tspVersion,
            secret = config.tspSecret,
            nonce = nonce,
            timestamp = timestamp,
        )
        val payload = JSONObject()
            .put("appId", config.tspAppId)
            .put("data", data)
            .put("requestId", requestId)
            .put("version", config.tspVersion)
            .put("sign", sign)
        val headers = linkedMapOf(
            "Content-Type" to "application/json; charset=UTF8",
            "timestamp" to timestamp,
            "nonce" to nonce,
            "userId" to userId,
            "access_token" to accessToken,
        )
        val url = config.tspBaseUrl.trimEnd('/') + PATH_TSP_STATUS
        val response = transport.send(ProtocolRequest("POST", url, headers, payload.toString()))
        val root = parseEnvelope(response, "TSP")
        val code = valueAsString(rawValue(root, "resultCode")).orEmpty()
        if (code !in SUCCESS_CODES) {
            if (code in TSP_AUTH_CODES) {
                throw ProtocolException(ProtocolErrorKind.AUTH, code, "TSP authentication failed ($code)")
            }
            throw ProtocolException(ProtocolErrorKind.API, code, "TSP API failed ($code)")
        }
        ensureHttpSuccess(response, "TSP")

        val status = decodeEmbedded(root, "data") as? JSONObject
            ?: throw invalidResponse("TSP status payload is missing")
        return CloudSnapshot(status)
    }

    private fun eappCall(eappToken: String, apiCode: String, bodyJson: String): Any? {
        validateEappConfig()
        val token = TokenTools.normalizeToken(eappToken)
        if (token.isEmpty()) {
            throw authError("missing_eapp_token", "eApp token is missing")
        }

        val timestamp = environment.eappTimestamp()
        val randomstr = environment.randomHex(16)
        val transactionId = environment.eappTransactionId(config.eappAppId)
        val sign = ExeedSigning.eAppSign(
            params = mapOf(
                "apiCode" to apiCode,
                "appId" to config.eappAppId,
                "randomstr" to randomstr,
                "timestamp" to timestamp,
                "transationid" to transactionId,
            ),
            secret = config.eappSecret,
        )
        val payload = JSONObject()
            .put("randomstr", randomstr)
            .put("apiCode", apiCode)
            .put("appId", config.eappAppId)
            .put("sign", sign)
            .put("transationid", transactionId)
            .put("body", bodyJson)
            .put("timestamp", timestamp)
        val headers = linkedMapOf(
            "Content-Type" to "application/json; charset=utf-8",
            "Authorization" to "Bearer $token",
            "terminal-type" to config.eappTerminalType,
            "enterpriseIdentity" to config.eappEnterpriseIdentity,
            "source" to config.eappSource,
            "app-version" to config.eappAppVersion,
        )
        val url = config.eappBaseUrl.trimEnd('/') + apiCode
        val response = transport.send(ProtocolRequest("POST", url, headers, payload.toString()))
        val root = parseEnvelope(response, "eApp")
        val code = valueAsString(rawValue(root, "errorCode"))
            ?: valueAsString(rawValue(root, "code")).orEmpty()
        if (code !in SUCCESS_CODES) {
            if (code in EAPP_AUTH_CODES) {
                throw ProtocolException(ProtocolErrorKind.AUTH, code, "eApp authentication failed ($code)")
            }
            throw ProtocolException(ProtocolErrorKind.API, code, "eApp API failed ($code)")
        }
        ensureHttpSuccess(response, "eApp")
        return decodeEmbedded(root, "body")
    }

    private fun parseEnvelope(response: ProtocolResponse, label: String): JSONObject {
        return try {
            JSONObject(response.body)
        } catch (_: JSONException) {
            if (response.statusCode !in 200..299) {
                throw ProtocolException(
                    ProtocolErrorKind.HTTP,
                    response.statusCode.toString(),
                    "$label returned HTTP ${response.statusCode}",
                )
            }
            throw invalidResponse("$label response is not valid JSON")
        }
    }

    private fun decodeEmbedded(root: JSONObject, key: String): Any? {
        val value = rawValue(root, key) ?: return null
        if (value !is String) {
            return value
        }
        val text = value.trim()
        if (text.isEmpty()) {
            return null
        }
        return try {
            if (text.startsWith("[")) JSONArray(text) else JSONObject(text)
        } catch (_: JSONException) {
            throw invalidResponse("$key is not valid JSON")
        }
    }

    private fun rawValue(obj: JSONObject, key: String): Any? {
        if (!obj.has(key) || obj.isNull(key)) {
            return null
        }
        return obj.get(key)
    }

    private fun valueAsString(value: Any?): String? {
        return when (value) {
            null, JSONObject.NULL -> null
            is String -> value
            is Number -> value.toString()
            else -> value.toString()
        }
    }

    private fun validateEappConfig() {
        if (config.eappBaseUrl.isBlank() || config.eappAppId.isBlank() || config.eappSecret.isBlank()) {
            throw ProtocolException(
                ProtocolErrorKind.CONFIGURATION,
                "eapp_config",
                "eApp protocol configuration is incomplete",
            )
        }
    }

    private fun validateTspConfig() {
        if (config.tspBaseUrl.isBlank() || config.tspAppId.isBlank() || config.tspSecret.isBlank()) {
            throw ProtocolException(
                ProtocolErrorKind.CONFIGURATION,
                "tsp_config",
                "TSP protocol configuration is incomplete",
            )
        }
    }

    private fun ensureHttpSuccess(response: ProtocolResponse, label: String) {
        if (response.statusCode !in 200..299) {
            throw ProtocolException(
                ProtocolErrorKind.HTTP,
                response.statusCode.toString(),
                "$label returned HTTP ${response.statusCode}",
            )
        }
    }

    private fun authError(code: String, message: String): ProtocolException =
        ProtocolException(ProtocolErrorKind.AUTH, code, message)

    private fun invalidResponse(message: String): ProtocolException =
        ProtocolException(ProtocolErrorKind.INVALID_RESPONSE, null, message)

    companion object {
        const val PATH_VEH_LIST = "/user/app/user/v1/veh/list"
        const val PATH_SDK_REFRESH = "/user/app/user/v1/sdk/refreshToken"
        const val PATH_TSP_STATUS = "/eAppData/vehicleRealtimeData/getVehicleConditionData"

        private val SUCCESS_CODES = setOf("", "0", "200")
        private val EAPP_AUTH_CODES = setOf("401", "999", "1001", "A00002")
        private val TSP_AUTH_CODES = setOf("999", "1001")
    }
}

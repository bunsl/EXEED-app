package com.example.exeed.data

import com.example.exeed.model.VehicleStatus
import com.example.exeed.model.VehicleSummary
import com.example.exeed.protocol.ExeedCloudClient
import com.example.exeed.protocol.ProtocolErrorKind
import com.example.exeed.protocol.ProtocolException
import com.example.exeed.protocol.SdkSession
import com.example.exeed.protocol.TokenTools
import java.time.Instant
import java.time.ZoneId
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext

interface CloudVehicleProvider {
    suspend fun listVehicles(): List<VehicleSummary>

    suspend fun getStatus(vehicleId: String): VehicleStatus
}

/**
 * Read-only cloud provider. It keeps the sdk_token session in memory, refreshes
 * it only near expiry, and retries once when TSP reports an authentication
 * failure. Non-auth and write operations are never retried.
 */
class ExeedCloudVehicleProvider(
    eappToken: String,
    private val client: ExeedCloudClient,
    private val nowEpochSeconds: () -> Long = { System.currentTimeMillis() / 1000 },
    private val nowInstant: () -> Instant = { Instant.now() },
    private val rawTimeZone: ZoneId = ZoneId.systemDefault(),
) : CloudVehicleProvider {
    private val eappToken = TokenTools.normalizeToken(eappToken)
    private val vinById = mutableMapOf<String, String>()
    private var session: SdkSession? = null

    override suspend fun listVehicles(): List<VehicleSummary> = withContext(Dispatchers.IO) {
        val records = client.fetchVehicles(eappToken)
        val summaries = records.map { CloudMapper.toVehicleSummary(it) }
        vinById.clear()
        records.forEachIndexed { index, record ->
            vinById[summaries[index].id] = record.vin
        }
        summaries
    }

    override suspend fun getStatus(vehicleId: String): VehicleStatus = withContext(Dispatchers.IO) {
        val vin = vinById[vehicleId]
            ?: throw IllegalArgumentException("Unknown cloud vehicle")
        var activeSession = ensureSession()
        val snapshot = try {
            client.fetchStatus(vin, activeSession.userId, activeSession.sdkToken)
        } catch (error: ProtocolException) {
            if (error.kind != ProtocolErrorKind.AUTH) {
                throw error
            }
            session = null
            activeSession = ensureSession()
            client.fetchStatus(vin, activeSession.userId, activeSession.sdkToken)
        }
        CloudMapper.toStatus(
            snapshot = snapshot,
            vehicleId = vehicleId,
            updatedAt = nowInstant(),
            rawTimeZone = rawTimeZone,
        )
    }

    private fun ensureSession(): SdkSession {
        val cached = session
        if (cached != null && !TokenTools.needsRefresh(cached.sdkToken, nowEpochSeconds())) {
            return cached
        }
        val refreshed = client.refreshSdkSession(eappToken)
        session = refreshed
        return refreshed
    }
}

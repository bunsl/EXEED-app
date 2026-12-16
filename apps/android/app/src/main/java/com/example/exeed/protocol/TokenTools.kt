package com.example.exeed.protocol

import java.nio.charset.StandardCharsets
import java.util.Base64

/**
 * Local token helpers. They read token metadata without verifying a signature;
 * only the upstream service can validate the token itself.
 */
object TokenTools {
    private val expiryPattern = Regex("\"exp\"\\s*:\\s*(\\d+)")

    fun normalizeToken(raw: String?): String {
        var value = raw?.trim().orEmpty()
        while (true) {
            val before = value
            value = value.trim().trim('"', '\'')
            if (value.startsWith("bearer", ignoreCase = true)) {
                value = value.substring("bearer".length).trim()
            }
            if (value == before) {
                return value
            }
        }
    }

    fun jwtExpiryEpochSeconds(token: String?): Long? {
        val normalized = normalizeToken(token)
        val raw = if (normalized.startsWith("NTSP")) normalized.substring(4) else normalized
        val parts = raw.split(".")
        if (parts.size < 2 || parts[1].isBlank()) {
            return null
        }

        val payload = try {
            var encoded = parts[1].replace('-', '+').replace('_', '/')
            val padding = (4 - encoded.length % 4) % 4
            encoded += "=".repeat(padding)
            String(Base64.getDecoder().decode(encoded), StandardCharsets.UTF_8)
        } catch (_: IllegalArgumentException) {
            return null
        }

        return expiryPattern.find(payload)?.groupValues?.getOrNull(1)?.toLongOrNull()
    }

    fun needsRefresh(
        token: String?,
        nowEpochSeconds: Long,
        marginSeconds: Long = 3600,
    ): Boolean {
        val expiry = jwtExpiryEpochSeconds(token) ?: return true
        return expiry - marginSeconds <= nowEpochSeconds
    }
}

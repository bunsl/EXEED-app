package com.example.exeed.protocol

import java.nio.charset.StandardCharsets
import java.security.MessageDigest
import java.util.Base64
import java.util.Locale
import javax.crypto.Mac
import javax.crypto.spec.SecretKeySpec

/**
 * Request signing primitives for the EXEED eApp gateway and NTSP/TSP gateway.
 *
 * The algorithms mirror the read-only protocol notes from EXEED-Ha, while the
 * test vectors in the repository are synthetic. No protocol credentials belong
 * in this file.
 */
object ExeedSigning {
    fun eAppSign(params: Map<String, String>, secret: String): String {
        val preimage = params.toSortedMap().entries
            .joinToString("&") { "${it.key}=${it.value}" } + "&secretKey=$secret"
        val digest = MessageDigest.getInstance("SHA-256")
            .digest(preimage.toByteArray(StandardCharsets.UTF_8))
        return encodeUpper(digest)
    }

    fun tspSign(
        appId: String,
        data: String,
        requestId: String,
        version: String,
        secret: String,
        nonce: String,
        timestamp: String,
    ): String {
        val preimage =
            "appId=$appId&data=$data&requestId=$requestId&version=$version" +
                "&secretKey=$secret&nonce=$nonce&timestamp=$timestamp"
        val mac = Mac.getInstance("HmacSHA256")
        mac.init(SecretKeySpec(secret.toByteArray(StandardCharsets.UTF_8), "HmacSHA256"))
        return encodeUpper(mac.doFinal(preimage.toByteArray(StandardCharsets.UTF_8)))
    }

    private fun encodeUpper(bytes: ByteArray): String =
        Base64.getEncoder().encodeToString(bytes).uppercase(Locale.US)
}

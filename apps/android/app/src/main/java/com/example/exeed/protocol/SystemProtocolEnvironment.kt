package com.example.exeed.protocol

import java.security.SecureRandom
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

class SystemProtocolEnvironment(
    private val timeSource: () -> Long = System::currentTimeMillis,
) : ProtocolEnvironment {
    private val random = SecureRandom()

    override fun eappTimestamp(): String {
        val millis = timeSource()
        val seconds = SimpleDateFormat("yyyyMMddHHmmss", Locale.US).format(Date(millis))
        return seconds + String.format(Locale.US, "%03d", millis % 1000)
    }

    override fun eappTransactionId(appId: String): String {
        val seconds = SimpleDateFormat("yyyyMMddHHmmss", Locale.US).format(Date(timeSource()))
        val digits = buildString(7) {
            repeat(7) { append(random.nextInt(10)) }
        }
        return appId + seconds + digits
    }

    override fun randomHex(byteCount: Int): String {
        val bytes = ByteArray(byteCount)
        random.nextBytes(bytes)
        return bytes.joinToString("") { "%02x".format(Locale.US, it.toInt() and 0xff) }
    }

    override fun randomAlphanumeric(length: Int): String {
        val alphabet = "0123456789abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ"
        return buildString(length) {
            repeat(length) { append(alphabet[random.nextInt(alphabet.length)]) }
        }
    }

    override fun nowMillis(): Long = timeSource()
}

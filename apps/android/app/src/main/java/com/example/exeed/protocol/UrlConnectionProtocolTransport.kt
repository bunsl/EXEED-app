package com.example.exeed.protocol

import java.net.HttpURLConnection
import java.net.URL
import java.nio.charset.StandardCharsets

/**
 * Blocking HTTP transport used by the cloud provider from an IO dispatcher.
 * Redirects are disabled so credentials are never forwarded to another host.
 */
class UrlConnectionProtocolTransport(
    private val connectTimeoutMs: Int = 15_000,
    private val readTimeoutMs: Int = 30_000,
) : ProtocolTransport {
    override fun send(request: ProtocolRequest): ProtocolResponse {
        val connection = (URL(request.url).openConnection() as HttpURLConnection).apply {
            requestMethod = request.method
            connectTimeout = connectTimeoutMs
            readTimeout = readTimeoutMs
            instanceFollowRedirects = false
            useCaches = false
            setRequestProperty("Accept", "application/json")
            request.headers.forEach { (name, value) -> setRequestProperty(name, value) }
        }

        try {
            val bytes = request.body?.toByteArray(StandardCharsets.UTF_8)
            if (bytes != null) {
                connection.doOutput = true
                connection.setFixedLengthStreamingMode(bytes.size)
                connection.outputStream.use { it.write(bytes) }
            }

            val statusCode = connection.responseCode
            val stream = if (statusCode in 200..299) connection.inputStream else connection.errorStream
            val body = stream?.bufferedReader(StandardCharsets.UTF_8)?.use { it.readText() }.orEmpty()
            return ProtocolResponse(statusCode = statusCode, body = body)
        } finally {
            connection.disconnect()
        }
    }
}

package com.example.exeed

import com.example.exeed.protocol.ProtocolRequest
import com.example.exeed.protocol.UrlConnectionProtocolTransport
import java.io.Closeable
import java.io.IOException
import java.net.InetAddress
import java.net.ServerSocket
import java.net.SocketException
import java.util.concurrent.atomic.AtomicReference
import kotlin.concurrent.thread
import org.junit.Assert.assertEquals
import org.junit.Test

class UrlConnectionProtocolTransportTest {
    @Test
    fun sendsHeadersAndBodyAndReadsSuccessAndErrorBodies() {
        TinyHttpServer().use { server ->
            val transport = UrlConnectionProtocolTransport(connectTimeoutMs = 2_000, readTimeoutMs = 2_000)

            val response = transport.send(
                ProtocolRequest(
                    method = "POST",
                    url = "http://127.0.0.1:${server.port}/echo",
                    headers = mapOf(
                        "Content-Type" to "application/json",
                        "X-Test" to "yes",
                    ),
                    body = "{\"hello\":\"world\"}",
                ),
            )

            assertEquals(200, response.statusCode)
            assertEquals("{\"ok\":true}", response.body)
            assertEquals("{\"hello\":\"world\"}", server.capturedBody.get())
            assertEquals("yes", server.capturedHeader.get())

            val error = transport.send(
                ProtocolRequest(
                    method = "GET",
                    url = "http://127.0.0.1:${server.port}/fail",
                    headers = emptyMap(),
                    body = null,
                ),
            )
            assertEquals(502, error.statusCode)
            assertEquals("gateway error", error.body)
        }
    }

    private class TinyHttpServer : Closeable {
        private val socket = ServerSocket(0, 50, InetAddress.getByName("127.0.0.1"))
        val port: Int get() = socket.localPort
        val capturedBody = AtomicReference<String>()
        val capturedHeader = AtomicReference<String>()
        @Volatile
        private var running = true
        private val serverThread = thread(isDaemon = true, name = "tiny-http-test") {
            while (running) {
                try {
                    socket.accept().use { client ->
                        val reader = client.getInputStream().bufferedReader(Charsets.UTF_8)
                        val requestLine = reader.readLine() ?: return@use
                        val headers = mutableMapOf<String, String>()
                        while (true) {
                            val line = reader.readLine() ?: break
                            if (line.isEmpty()) {
                                break
                            }
                            val separator = line.indexOf(':')
                            if (separator > 0) {
                                headers[line.substring(0, separator).trim().lowercase()] =
                                    line.substring(separator + 1).trim()
                            }
                        }
                        val contentLength = headers["content-length"]?.toIntOrNull() ?: 0
                        val body = if (contentLength > 0) {
                            val chars = CharArray(contentLength)
                            var read = 0
                            while (read < contentLength) {
                                val count = reader.read(chars, read, contentLength - read)
                                if (count < 0) {
                                    break
                                }
                                read += count
                            }
                            String(chars, 0, read)
                        } else {
                            ""
                        }

                        val path = requestLine.split(' ').getOrNull(1).orEmpty()
                        val status = if (path == "/fail") 502 else 200
                        if (path == "/echo") {
                            capturedBody.set(body)
                            capturedHeader.set(headers["x-test"])
                        }
                        val responseBody = if (status == 502) "gateway error" else "{\"ok\":true}"
                        val bytes = responseBody.toByteArray(Charsets.UTF_8)
                        val reason = if (status == 200) "OK" else "Bad Gateway"
                        val response = "HTTP/1.1 $status $reason\r\n" +
                            "Content-Type: application/json\r\n" +
                            "Content-Length: ${bytes.size}\r\n" +
                            "Connection: close\r\n\r\n"
                        client.getOutputStream().use { output ->
                            output.write(response.toByteArray(Charsets.UTF_8))
                            output.write(bytes)
                            output.flush()
                        }
                    }
                } catch (_: SocketException) {
                    if (running) {
                        throw IOException("Test server socket failed")
                    }
                } catch (error: IOException) {
                    if (running) {
                        throw error
                    }
                }
            }
        }

        override fun close() {
            running = false
            socket.close()
            serverThread.join(2_000)
        }
    }
}

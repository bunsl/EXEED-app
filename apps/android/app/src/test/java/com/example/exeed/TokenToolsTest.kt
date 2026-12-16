package com.example.exeed

import com.example.exeed.protocol.TokenTools
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class TokenToolsTest {
    private val token =
        "eyJhbGciOiJub25lIiwidHlwIjoiSldUIn0." +
            "eyJleHAiOjE3OTY1MDAwMDAsInN1YiI6InRlc3Qtc2Vzc2lvbiJ9.test-signature"
    private val noExpiryToken =
        "eyJhbGciOiJub25lIiwidHlwIjoiSldUIn0.eyJzdWIiOiJuby1leHAifQ.test-signature"
    private val nonNumericExpiryToken =
        "eyJhbGciOiJub25lIiwidHlwIjoiSldUIn0." +
            "eyJleHAiOiJub3QtYS1udW1iZXIifQ.test-signature"

    @Test
    fun normalizesQuotesAndBearerPrefixes() {
        assertEquals(token, TokenTools.normalizeToken(token))
        assertEquals(token, TokenTools.normalizeToken("Bearer $token"))
        assertEquals(token, TokenTools.normalizeToken(" \"Bearer  $token \" "))
        assertEquals("", TokenTools.normalizeToken(null))
    }

    @Test
    fun parsesJwtExpiryWithoutVerifyingSignature() {
        assertEquals(1796500000L, TokenTools.jwtExpiryEpochSeconds(token))
        assertEquals(1796500000L, TokenTools.jwtExpiryEpochSeconds("Bearer $token"))
        assertEquals(1796500000L, TokenTools.jwtExpiryEpochSeconds("NTSP$token"))
        assertNull(TokenTools.jwtExpiryEpochSeconds(noExpiryToken))
        assertNull(TokenTools.jwtExpiryEpochSeconds(nonNumericExpiryToken))
        assertNull(TokenTools.jwtExpiryEpochSeconds("not-a-jwt"))
    }

    @Test
    fun refreshDecisionUsesExpiryMargin() {
        assertFalse(TokenTools.needsRefresh(token, nowEpochSeconds = 1796496000L))
        assertTrue(TokenTools.needsRefresh(token, nowEpochSeconds = 1796496400L))
        assertTrue(TokenTools.needsRefresh("missing-expiry", nowEpochSeconds = 0L))
        assertTrue(TokenTools.needsRefresh(null, nowEpochSeconds = 0L))
    }
}

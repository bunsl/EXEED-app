package com.example.exeed

import com.example.exeed.util.compactNumber
import com.example.exeed.util.formatNumber
import com.example.exeed.util.kpaToBar
import com.example.exeed.util.relativeTime
import java.time.Instant
import org.junit.Assert.assertEquals
import org.junit.Test

class FormattersTest {
    private val now = Instant.parse("2026-12-16T05:00:00Z")

    @Test
    fun formatsRelativeTimes() {
        assertEquals("刚刚", relativeTime("2026-12-16T04:59:40Z", now))
        assertEquals("15 分钟前", relativeTime("2026-12-16T04:45:00Z", now))
        assertEquals("3 小时前", relativeTime("2026-12-16T02:00:00Z", now))
        assertEquals("2 天前", relativeTime("2026-12-14T05:00:00Z", now))
        assertEquals("--", relativeTime("not-a-date", now))
    }

    @Test
    fun formatsNumbersAndTyreUnits() {
        assertEquals("1,180", formatNumber(1180))
        assertEquals("2.4", kpaToBar(240.0))
        assertEquals("24", compactNumber(24.0))
        assertEquals("29.5", compactNumber(29.5))
    }
}

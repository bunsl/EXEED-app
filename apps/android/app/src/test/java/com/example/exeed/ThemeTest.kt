package com.example.exeed

import androidx.compose.ui.graphics.Color
import com.example.exeed.ui.theme.AppThemeMode
import com.example.exeed.ui.theme.resolveExeedPalette
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import kotlin.math.pow

class ThemeTest {
    @Test
    fun explicitModesIgnoreTimeAndBattery() {
        val dark = resolveExeedPalette(AppThemeMode.DARK, 70, 12 * 60)
        val light = resolveExeedPalette(AppThemeMode.LIGHT, 10, 23 * 60)

        assertTrue(dark.isDark)
        assertFalse(light.isDark)
    }

    @Test
    fun autoModeUsesLocalDaylightWindow() {
        assertTrue(resolveExeedPalette(AppThemeMode.AUTO, 70, 5 * 60 + 59).isDark)
        assertFalse(resolveExeedPalette(AppThemeMode.AUTO, 70, 6 * 60).isDark)
        assertFalse(resolveExeedPalette(AppThemeMode.AUTO, 70, 17 * 60 + 59).isDark)
        assertTrue(resolveExeedPalette(AppThemeMode.AUTO, 70, 18 * 60).isDark)
    }

    @Test
    fun autoAccentTracksBatterySoc() {
        val high = resolveExeedPalette(AppThemeMode.AUTO, 80, 12 * 60)
        val medium = resolveExeedPalette(AppThemeMode.AUTO, 45, 12 * 60)
        val low = resolveExeedPalette(AppThemeMode.AUTO, 15, 12 * 60)

        assertEquals(Color(0xFF006F64), high.accent)
        assertEquals(Color(0xFF0B5FA9), medium.accent)
        assertEquals(Color(0xFF994A00), low.accent)
        assertEquals(Color(0xFFFFB02E), resolveExeedPalette(AppThemeMode.AUTO, 10, 23 * 60).accent)
    }

    @Test
    fun autoUnknownBatteryKeepsBaseAccent() {
        val noon = resolveExeedPalette(AppThemeMode.AUTO, null, 12 * 60)
        val night = resolveExeedPalette(AppThemeMode.AUTO, null, 22 * 60)

        assertEquals(resolveExeedPalette(AppThemeMode.LIGHT, null, 0).accent, noon.accent)
        assertEquals(resolveExeedPalette(AppThemeMode.DARK, null, 0).accent, night.accent)
    }

    @Test
    fun keyForegroundBackgroundPairsMeetAaContrast() {
        val palettes = listOf(
            resolveExeedPalette(AppThemeMode.DARK, null, 0),
            resolveExeedPalette(AppThemeMode.LIGHT, null, 0),
            resolveExeedPalette(AppThemeMode.AUTO, 80, 12 * 60),
            resolveExeedPalette(AppThemeMode.AUTO, 45, 12 * 60),
            resolveExeedPalette(AppThemeMode.AUTO, 15, 12 * 60),
            resolveExeedPalette(AppThemeMode.AUTO, 80, 23 * 60),
            resolveExeedPalette(AppThemeMode.AUTO, 45, 23 * 60),
            resolveExeedPalette(AppThemeMode.AUTO, 15, 23 * 60),
        )
        for (palette in palettes) {
            val pairs = listOf(
                palette.textPrimary to palette.background,
                palette.textPrimary to palette.surface,
                palette.textMuted to palette.background,
                palette.textFaint to palette.background,
                palette.accent to palette.background,
                palette.accent to palette.surface,
                palette.onAccent to palette.accent,
                palette.warn to palette.background,
                palette.onWarn to palette.warn,
                palette.textPrimary to palette.heroTop,
            )
            for ((foreground, background) in pairs) {
                assertTrue(
                    "Contrast $foreground on $background was ${contrast(foreground, background)}",
                    contrast(foreground, background) >= 4.5,
                )
            }
        }
    }

    private fun contrast(first: Color, second: Color): Double {
        val a = luminance(first)
        val b = luminance(second)
        return (maxOf(a, b) + 0.05) / (minOf(a, b) + 0.05)
    }

    private fun luminance(color: Color): Double {
        fun channel(value: Float): Double {
            val srgb = value.toDouble()
            return if (srgb <= 0.04045) srgb / 12.92 else ((srgb + 0.055) / 1.055).pow(2.4)
        }
        return 0.2126 * channel(color.red) + 0.7152 * channel(color.green) + 0.0722 * channel(color.blue)
    }
}

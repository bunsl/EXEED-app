package com.example.exeed.ui.theme

import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.darkColorScheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.compose.ui.graphics.Color
import java.time.LocalTime

enum class AppThemeMode(val storageValue: String, val label: String) {
    DARK("dark", "深色"),
    LIGHT("light", "白天"),
    AUTO("auto", "自动");

    companion object {
        fun fromStorage(value: String?): AppThemeMode {
            return entries.firstOrNull { it.storageValue == value } ?: AUTO
        }
    }
}

data class ExeedPalette(
    val isDark: Boolean,
    val background: Color,
    val surface: Color,
    val surfaceLow: Color,
    val surfaceHigh: Color,
    val line: Color,
    val lineStrong: Color,
    val textPrimary: Color,
    val textMuted: Color,
    val textFaint: Color,
    val accent: Color,
    val accentBlue: Color,
    val accentSoft: Color,
    val onAccent: Color,
    val warn: Color,
    val onWarn: Color,
    val heroTop: Color,
    val noticeBg: Color,
)

private val DarkPalette = ExeedPalette(
    isDark = true,
    background = Color(0xFF05080B),
    surface = Color(0xFF0C1319),
    surfaceLow = Color(0xFF0A1015),
    surfaceHigh = Color(0xFF101A22),
    line = Color(0x12FFFFFF),
    lineStrong = Color(0x24FFFFFF),
    textPrimary = Color(0xFFE9F1F6),
    textMuted = Color(0xFF8799A6),
    textFaint = Color(0xFF70828F),
    accent = Color(0xFF00E5C0),
    accentBlue = Color(0xFF3AA8FF),
    accentSoft = Color(0x2100E5C0),
    onAccent = Color(0xFF03231D),
    warn = Color(0xFFFFB02E),
    onWarn = Color(0xFF2B1900),
    heroTop = Color(0xFF0E171E),
    noticeBg = Color(0xFF0A1318),
)

private val LightPalette = ExeedPalette(
    isDark = false,
    background = Color(0xFFF2F6F8),
    surface = Color(0xFFFFFFFF),
    surfaceLow = Color(0xFFF8FBFC),
    surfaceHigh = Color(0xFFE7EEF2),
    line = Color(0x12000000),
    lineStrong = Color(0x24000000),
    textPrimary = Color(0xFF0E1A22),
    textMuted = Color(0xFF4F6070),
    textFaint = Color(0xFF62717F),
    accent = Color(0xFF006F64),
    accentBlue = Color(0xFF0B5FA9),
    accentSoft = Color(0x1F006F64),
    onAccent = Color(0xFFFFFFFF),
    warn = Color(0xFF994A00),
    onWarn = Color(0xFFFFFFFF),
    heroTop = Color(0xFFEAF2F5),
    noticeBg = Color(0xFFEAF2F5),
)

/**
 * Auto mode: light between 06:00 and 18:00 local time; accent hue follows SOC
 * (brand teal at >= 60%, blue at 30-59%, amber below 30% or when SOC is unknown).
 */
internal fun resolveExeedPalette(
    mode: AppThemeMode,
    batterySoc: Int?,
    minuteOfDay: Int,
): ExeedPalette {
    val base = when (mode) {
        AppThemeMode.DARK -> DarkPalette
        AppThemeMode.LIGHT -> LightPalette
        AppThemeMode.AUTO -> if (minuteOfDay in 360 until 1080) LightPalette else DarkPalette
    }
    if (mode != AppThemeMode.AUTO) {
        return base
    }
    val soc = batterySoc ?: return base
    val accent = when {
        soc >= 60 -> if (base.isDark) Color(0xFF00E5C0) else Color(0xFF006F64)
        soc >= 30 -> if (base.isDark) Color(0xFF3AA8FF) else Color(0xFF0B5FA9)
        else -> if (base.isDark) Color(0xFFFFB02E) else Color(0xFF994A00)
    }
    val onAccent = when {
        soc < 30 -> if (base.isDark) Color(0xFF2B1900) else Color(0xFFFFFFFF)
        else -> if (base.isDark) Color(0xFF03231D) else Color(0xFFFFFFFF)
    }
    return base.copy(
        accent = accent,
        accentSoft = accent.copy(alpha = if (base.isDark) 0.13f else 0.12f),
        onAccent = onAccent,
    )
}

object ExeedThemeState {
    var mode by mutableStateOf(AppThemeMode.AUTO)
    var batterySoc by mutableStateOf<Int?>(null)
    var minuteOfDay by mutableIntStateOf(currentMinuteOfDay())
        private set

    val palette: ExeedPalette
        get() = resolveExeedPalette(mode, batterySoc, minuteOfDay)

    fun refreshMinute() {
        minuteOfDay = currentMinuteOfDay()
    }

    private fun currentMinuteOfDay(): Int {
        val now = LocalTime.now()
        return now.hour * 60 + now.minute
    }
}

object ExeedColors {
    private val palette: ExeedPalette
        get() = ExeedThemeState.palette

    val Background: Color get() = palette.background
    val Surface: Color get() = palette.surface
    val SurfaceHigh: Color get() = palette.surfaceHigh
    val SurfaceLow: Color get() = palette.surfaceLow
    val Line: Color get() = palette.line
    val LineStrong: Color get() = palette.lineStrong
    val TextPrimary: Color get() = palette.textPrimary
    val TextMuted: Color get() = palette.textMuted
    val TextFaint: Color get() = palette.textFaint
    val Accent: Color get() = palette.accent
    val AccentBlue: Color get() = palette.accentBlue
    val AccentSoft: Color get() = palette.accentSoft
    val OnAccent: Color get() = palette.onAccent
    val Warn: Color get() = palette.warn
    val OnWarn: Color get() = palette.onWarn
    val HeroTop: Color get() = palette.heroTop
    val NoticeBg: Color get() = palette.noticeBg
}

@Composable
fun ExeedTheme(content: @Composable () -> Unit) {
    val palette = ExeedThemeState.palette
    val colorScheme = if (palette.isDark) {
        darkColorScheme(
            primary = palette.accent,
            onPrimary = palette.onAccent,
            background = palette.background,
            onBackground = palette.textPrimary,
            surface = palette.surface,
            onSurface = palette.textPrimary,
            surfaceVariant = palette.surfaceHigh,
            onSurfaceVariant = palette.textMuted,
            outline = palette.lineStrong,
            error = palette.warn,
            onError = palette.onWarn,
        )
    } else {
        lightColorScheme(
            primary = palette.accent,
            onPrimary = palette.onAccent,
            background = palette.background,
            onBackground = palette.textPrimary,
            surface = palette.surface,
            onSurface = palette.textPrimary,
            surfaceVariant = palette.surfaceHigh,
            onSurfaceVariant = palette.textMuted,
            outline = palette.lineStrong,
            error = palette.warn,
            onError = palette.onWarn,
        )
    }
    MaterialTheme(
        colorScheme = colorScheme,
        content = content,
    )
}

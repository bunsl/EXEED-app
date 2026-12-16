package com.example.exeed.ui.theme

import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.darkColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.Color

object ExeedColors {
    val Background = Color(0xFF05080B)
    val Surface = Color(0xFF0C1319)
    val SurfaceHigh = Color(0xFF101A22)
    val SurfaceLow = Color(0xFF0A1015)
    val Line = Color(0x12FFFFFF)
    val LineStrong = Color(0x24FFFFFF)
    val TextPrimary = Color(0xFFE9F1F6)
    val TextMuted = Color(0xFF8799A6)
    val TextFaint = Color(0xFF5C6E7A)
    val Accent = Color(0xFF00E5C0)
    val AccentBlue = Color(0xFF3AA8FF)
    val AccentSoft = Color(0x2100E5C0)
    val OnAccent = Color(0xFF03231D)
    val Warn = Color(0xFFFFB02E)
}

private val ExeedColorScheme = darkColorScheme(
    primary = ExeedColors.Accent,
    onPrimary = ExeedColors.OnAccent,
    background = ExeedColors.Background,
    onBackground = ExeedColors.TextPrimary,
    surface = ExeedColors.Surface,
    onSurface = ExeedColors.TextPrimary,
    surfaceVariant = ExeedColors.SurfaceHigh,
    onSurfaceVariant = ExeedColors.TextMuted,
    outline = ExeedColors.LineStrong,
    error = ExeedColors.Warn,
)

@Composable
fun ExeedTheme(content: @Composable () -> Unit) {
    MaterialTheme(
        colorScheme = ExeedColorScheme,
        content = content,
    )
}

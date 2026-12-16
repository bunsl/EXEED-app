import Observation
import SwiftUI

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255.0,
            green: Double((hex >> 8) & 0xFF) / 255.0,
            blue: Double(hex & 0xFF) / 255.0,
            opacity: opacity
        )
    }
}

enum AppThemeMode: String, CaseIterable {
    case dark
    case light
    case auto

    static let defaultsKey = "exeed.themeMode"

    var label: String {
        switch self {
        case .dark: return "深色"
        case .light: return "白天"
        case .auto: return "自动"
        }
    }
}

struct ExeedPalette {
    let isDark: Bool
    let background: Color
    let surface: Color
    let surfaceLow: Color
    let surfaceHigh: Color
    let line: Color
    let lineStrong: Color
    let textPrimary: Color
    let textMuted: Color
    let textFaint: Color
    let accent: Color
    let accentBlue: Color
    let accentSoft: Color
    let onAccent: Color
    let warn: Color
    let onWarn: Color
    let heroTop: Color
    let noticeBg: Color
}

private let darkPalette = ExeedPalette(
    isDark: true,
    background: Color(hex: 0x05080B),
    surface: Color(hex: 0x0C1319),
    surfaceLow: Color(hex: 0x0A1015),
    surfaceHigh: Color(hex: 0x101A22),
    line: Color.white.opacity(0.07),
    lineStrong: Color.white.opacity(0.14),
    textPrimary: Color(hex: 0xE9F1F6),
    textMuted: Color(hex: 0x8799A6),
    textFaint: Color(hex: 0x70828F),
    accent: Color(hex: 0x00E5C0),
    accentBlue: Color(hex: 0x3AA8FF),
    accentSoft: Color(hex: 0x00E5C0, opacity: 0.13),
    onAccent: Color(hex: 0x03231D),
    warn: Color(hex: 0xFFB02E),
    onWarn: Color(hex: 0x2B1900),
    heroTop: Color(hex: 0x0E171E),
    noticeBg: Color(hex: 0x0A1318)
)

private let lightPalette = ExeedPalette(
    isDark: false,
    background: Color(hex: 0xF2F6F8),
    surface: Color(hex: 0xFFFFFF),
    surfaceLow: Color(hex: 0xF8FBFC),
    surfaceHigh: Color(hex: 0xE7EEF2),
    line: Color.black.opacity(0.07),
    lineStrong: Color.black.opacity(0.14),
    textPrimary: Color(hex: 0x0E1A22),
    textMuted: Color(hex: 0x4F6070),
    textFaint: Color(hex: 0x62717F),
    accent: Color(hex: 0x006F64),
    accentBlue: Color(hex: 0x0B5FA9),
    accentSoft: Color(hex: 0x006F64, opacity: 0.12),
    onAccent: Color(hex: 0xFFFFFF),
    warn: Color(hex: 0x994A00),
    onWarn: Color(hex: 0xFFFFFF),
    heroTop: Color(hex: 0xEAF2F5),
    noticeBg: Color(hex: 0xEAF2F5)
)

func resolveThemePalette(mode: AppThemeMode, batterySoc: Int?, minuteOfDay: Int) -> ExeedPalette {
    let base: ExeedPalette
    switch mode {
    case .dark:
        base = darkPalette
    case .light:
        base = lightPalette
    case .auto:
        base = (minuteOfDay >= 360 && minuteOfDay < 1080) ? lightPalette : darkPalette
    }
    guard mode == .auto, let soc = batterySoc else {
        return base
    }
    let accentHex: UInt32
    let onAccentHex: UInt32
    if soc >= 60 {
        accentHex = base.isDark ? 0x00E5C0 : 0x006F64
        onAccentHex = base.isDark ? 0x03231D : 0xFFFFFF
    } else if soc >= 30 {
        accentHex = base.isDark ? 0x3AA8FF : 0x0B5FA9
        onAccentHex = base.isDark ? 0x03231D : 0xFFFFFF
    } else {
        accentHex = base.isDark ? 0xFFB02E : 0x994A00
        onAccentHex = base.isDark ? 0x2B1900 : 0xFFFFFF
    }
    return ExeedPalette(
        isDark: base.isDark,
        background: base.background,
        surface: base.surface,
        surfaceLow: base.surfaceLow,
        surfaceHigh: base.surfaceHigh,
        line: base.line,
        lineStrong: base.lineStrong,
        textPrimary: base.textPrimary,
        textMuted: base.textMuted,
        textFaint: base.textFaint,
        accent: Color(hex: accentHex),
        accentBlue: base.accentBlue,
        accentSoft: Color(hex: accentHex, opacity: base.isDark ? 0.13 : 0.12),
        onAccent: Color(hex: onAccentHex),
        warn: base.warn,
        onWarn: base.onWarn,
        heroTop: base.heroTop,
        noticeBg: base.noticeBg
    )
}

@Observable
final class ThemeState {
    static let shared = ThemeState()

    var mode: AppThemeMode = .auto
    var batterySoc: Int?
    var minuteOfDay: Int = ThemeState.currentMinuteOfDay()

    var palette: ExeedPalette {
        resolveThemePalette(mode: mode, batterySoc: batterySoc, minuteOfDay: minuteOfDay)
    }

    func refreshMinute() {
        minuteOfDay = ThemeState.currentMinuteOfDay()
    }

    private static func currentMinuteOfDay() -> Int {
        let parts = Calendar.current.dateComponents([.hour, .minute], from: Date())
        return (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
    }
}

enum Theme {
    private static var palette: ExeedPalette { ThemeState.shared.palette }

    static var isDark: Bool { palette.isDark }
    static var background: Color { palette.background }
    static var surface: Color { palette.surface }
    static var surfaceLow: Color { palette.surfaceLow }
    static var surfaceHigh: Color { palette.surfaceHigh }
    static var line: Color { palette.line }
    static var lineStrong: Color { palette.lineStrong }
    static var textPrimary: Color { palette.textPrimary }
    static var textMuted: Color { palette.textMuted }
    static var textFaint: Color { palette.textFaint }
    static var accent: Color { palette.accent }
    static var accentBlue: Color { palette.accentBlue }
    static var accentSoft: Color { palette.accentSoft }
    static var warn: Color { palette.warn }
    static var onAccent: Color { palette.onAccent }
    static var onWarn: Color { palette.onWarn }
    static var heroTop: Color { palette.heroTop }
    static var noticeBg: Color { palette.noticeBg }

    static let cardShape = RoundedRectangle(cornerRadius: 24, style: .continuous)
    static let tileShape = RoundedRectangle(cornerRadius: 18, style: .continuous)
    static var heroGradient: LinearGradient {
        LinearGradient(
            colors: [palette.heroTop, palette.surfaceLow],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
    static var cardGradient: LinearGradient {
        LinearGradient(
            colors: [palette.surface, palette.surfaceLow],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
}

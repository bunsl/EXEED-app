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

enum Theme {
    static let background = Color(hex: 0x05080B)
    static let surface = Color(hex: 0x0C1319)
    static let surfaceLow = Color(hex: 0x0A1015)
    static let surfaceHigh = Color(hex: 0x101A22)
    static let line = Color.white.opacity(0.07)
    static let lineStrong = Color.white.opacity(0.14)
    static let textPrimary = Color(hex: 0xE9F1F6)
    static let textMuted = Color(hex: 0x8799A6)
    static let textFaint = Color(hex: 0x5C6E7A)
    static let accent = Color(hex: 0x00E5C0)
    static let accentBlue = Color(hex: 0x3AA8FF)
    static let accentSoft = Color(hex: 0x00E5C0, opacity: 0.13)
    static let warn = Color(hex: 0xFFB02E)
    static let onAccent = Color(hex: 0x03231D)
    static let cardShape = RoundedRectangle(cornerRadius: 24, style: .continuous)
    static let tileShape = RoundedRectangle(cornerRadius: 18, style: .continuous)
    static let heroGradient = LinearGradient(
        colors: [Color(hex: 0x0E171E), Color(hex: 0x0A1015)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
    static let cardGradient = LinearGradient(
        colors: [Color(hex: 0x0C1319), Color(hex: 0x0A1015)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
}

import Foundation

public enum VehicleFormatting {
    public static func relativeTime(_ iso: String, now: Date = Date()) -> String {
        guard let date = parse(iso) else {
            return "--"
        }

        let seconds = max(0, Int(now.timeIntervalSince(date)))
        if seconds < 60 {
            return "刚刚"
        }
        if seconds < 3600 {
            return "\(seconds / 60) 分钟前"
        }
        if seconds < 86_400 {
            return "\(seconds / 3600) 小时前"
        }
        return "\(seconds / 86_400) 天前"
    }

    public static func number(_ value: Int) -> String {
        let formatter = NumberFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.numberStyle = .decimal
        formatter.usesGroupingSeparator = true
        formatter.groupingSeparator = ","
        return formatter.string(from: NSNumber(value: value)) ?? String(value)
    }

    public static func kpaToBar(_ value: Double) -> String {
        let formatter = NumberFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.minimumFractionDigits = 1
        formatter.maximumFractionDigits = 1
        return formatter.string(from: NSNumber(value: value / 100.0)) ?? String(value / 100.0)
    }

    public static func compactNumber(_ value: Double) -> String {
        if value.truncatingRemainder(dividingBy: 1) == 0 {
            return String(Int(value))
        }
        return String(format: "%.1f", value).replacingOccurrences(of: ",", with: ".")
    }

    public static func formatEpochSeconds(_ epochSeconds: Int) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd HH:mm"
        return formatter.string(from: Date(timeIntervalSince1970: TimeInterval(epochSeconds)))
    }

    private static func parse(_ iso: String) -> Date? {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        if let date = formatter.date(from: iso) {
            return date
        }

        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter.date(from: iso)
    }
}

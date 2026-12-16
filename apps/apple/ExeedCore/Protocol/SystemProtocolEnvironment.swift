import Foundation

public struct SystemProtocolEnvironment: ProtocolEnvironment {
    public init() {}

    public func eappTimestamp() -> String {
        let now = Date()
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyyMMddHHmmss"
        let seconds = formatter.string(from: now)
        let millis = Int64(now.timeIntervalSince1970 * 1000) % 1000
        return seconds + String(format: "%03d", Int(millis))
    }

    public func eappTransactionId(appId: String) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyyMMddHHmmss"
        let seconds = formatter.string(from: Date())
        let digits = (0..<7).map { _ in String(Int.random(in: 0...9)) }.joined()
        return appId + seconds + digits
    }

    public func randomHex(byteCount: Int) -> String {
        (0..<byteCount)
            .map { _ in String(format: "%02x", Int(UInt8.random(in: 0...255))) }
            .joined()
    }

    public func randomAlphanumeric(length: Int) -> String {
        let alphabet = Array("0123456789abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ")
        return String((0..<length).map { _ in alphabet[Int.random(in: 0..<alphabet.count)] })
    }

    public func nowMillis() -> Int64 {
        Int64(Date().timeIntervalSince1970 * 1000)
    }
}

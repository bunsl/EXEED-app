import Foundation

/// Local token helpers. They read token metadata without verifying a signature;
/// only the upstream service can validate the token itself.
public enum TokenTools {
    private static let trimCharacters = CharacterSet.whitespacesAndNewlines
        .union(CharacterSet(charactersIn: "\"'"))

    public static func normalizeToken(_ raw: String?) -> String {
        var value = raw ?? ""
        while true {
            let before = value
            value = value.trimmingCharacters(in: trimCharacters)
            if value.lowercased().hasPrefix("bearer") {
                value = String(value.dropFirst("bearer".count))
                    .trimmingCharacters(in: trimCharacters)
            }
            if value == before {
                return value
            }
        }
    }

    public static func jwtExpiryEpochSeconds(_ token: String?) -> Int? {
        let normalized = normalizeToken(token)
        let raw = normalized.hasPrefix("NTSP") ? String(normalized.dropFirst(4)) : normalized
        let parts = raw.split(separator: ".", omittingEmptySubsequences: false)
        guard parts.count >= 2, !parts[1].isEmpty else {
            return nil
        }

        var encoded = String(parts[1])
            .replacingOccurrences(of: "-", with: "+")
            .replacingOccurrences(of: "_", with: "/")
        let remainder = encoded.count % 4
        if remainder > 0 {
            encoded += String(repeating: "=", count: 4 - remainder)
        }

        guard let data = Data(base64Encoded: encoded),
              let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return nil
        }
        if let number = object["exp"] as? NSNumber {
            return number.intValue
        }
        if let value = object["exp"] as? Double {
            return Int(value)
        }
        return nil
    }

    public static func needsRefresh(
        _ token: String?,
        nowEpochSeconds: Int,
        marginSeconds: Int = 3600
    ) -> Bool {
        guard let expiry = jwtExpiryEpochSeconds(token) else {
            return true
        }
        return expiry - marginSeconds <= nowEpochSeconds
    }
}

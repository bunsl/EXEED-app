import CryptoKit
import Foundation

/// Signing primitives for the EXEED eApp gateway and NTSP/TSP gateway.
///
/// The algorithms mirror the read-only protocol notes from EXEED-Ha. All
/// vectors in the repository are synthetic; protocol credentials are injected
/// at build or runtime and never belong in source control.
public enum ExeedSigning {
    public static func eAppSign(params: [String: String], secret: String) -> String {
        let canonical = params.keys.sorted().map { key in
            "\(key)=\(params[key] ?? "")"
        }.joined(separator: "&")
        let preimage = canonical + "&secretKey=" + secret
        let digest = SHA256.hash(data: Data(preimage.utf8))
        return Data(digest).base64EncodedString().uppercased()
    }

    public static func tspSign(
        appId: String,
        data: String,
        requestId: String,
        version: String,
        secret: String,
        nonce: String,
        timestamp: String
    ) -> String {
        let preimage =
            "appId=\(appId)&data=\(data)&requestId=\(requestId)&version=\(version)" +
            "&secretKey=\(secret)&nonce=\(nonce)&timestamp=\(timestamp)"
        let key = SymmetricKey(data: Data(secret.utf8))
        let mac = HMAC<SHA256>.authenticationCode(for: Data(preimage.utf8), using: key)
        return Data(mac).base64EncodedString().uppercased()
    }
}

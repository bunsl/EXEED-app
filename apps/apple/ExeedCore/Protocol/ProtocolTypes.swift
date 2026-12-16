import Foundation

/// App-level protocol configuration. The app id and secret are not user
/// credentials; product builds inject them from release configuration.
public struct ExeedProtocolConfig: Sendable {
    public let eappAppId: String
    public let eappSecret: String
    public let tspAppId: String
    public let tspSecret: String
    public let eappBaseUrl: String
    public let tspBaseUrl: String
    public let eappAppVersion: String
    public let eappSource: String
    public let eappTerminalType: String
    public let eappEnterpriseIdentity: String
    public let tspVersion: String

    public init(
        eappAppId: String,
        eappSecret: String,
        tspAppId: String,
        tspSecret: String,
        eappBaseUrl: String = "https://eapp-gw.lionaitech.com",
        tspBaseUrl: String = "https://cloudrivechery.mychery.com",
        eappAppVersion: String = "2.1.1",
        eappSource: String = "EXEED",
        eappTerminalType: String = "android",
        eappEnterpriseIdentity: String = "1",
        tspVersion: String = "0100"
    ) {
        self.eappAppId = eappAppId
        self.eappSecret = eappSecret
        self.tspAppId = tspAppId
        self.tspSecret = tspSecret
        self.eappBaseUrl = eappBaseUrl
        self.tspBaseUrl = tspBaseUrl
        self.eappAppVersion = eappAppVersion
        self.eappSource = eappSource
        self.eappTerminalType = eappTerminalType
        self.eappEnterpriseIdentity = eappEnterpriseIdentity
        self.tspVersion = tspVersion
    }
}

public struct ProtocolRequest: Sendable {
    public let method: String
    public let url: String
    public let headers: [String: String]
    public let body: String?

    public init(method: String, url: String, headers: [String: String], body: String?) {
        self.method = method
        self.url = url
        self.headers = headers
        self.body = body
    }
}

public struct ProtocolResponse: Sendable {
    public let statusCode: Int
    public let body: String

    public init(statusCode: Int, body: String) {
        self.statusCode = statusCode
        self.body = body
    }
}

public protocol ProtocolTransport {
    func send(_ request: ProtocolRequest) async throws -> ProtocolResponse
}

/// Time and random sources are injected so request construction can be tested
/// against shared vectors without global state.
public protocol ProtocolEnvironment {
    func eappTimestamp() -> String
    func eappTransactionId(appId: String) -> String
    func randomHex(byteCount: Int) -> String
    func randomAlphanumeric(length: Int) -> String
    func nowMillis() -> Int64
}

public enum ProtocolErrorKind: String, Sendable {
    case configuration
    case auth
    case api
    case http
    case invalidResponse
}

public struct ProtocolError: Error, Equatable, LocalizedError {
    public let kind: ProtocolErrorKind
    public let code: String?
    public let message: String

    public init(kind: ProtocolErrorKind, code: String?, message: String) {
        self.kind = kind
        self.code = code
        self.message = message
    }

    public var errorDescription: String? {
        message
    }
}

public struct SdkSession: Sendable {
    public let sdkToken: String
    public let sdkRefreshToken: String?
    public let userId: String
    public let telephone: String?
    public let ntspUserId: String?
    public let expiresAtEpochSeconds: Int?

    public init(
        sdkToken: String,
        sdkRefreshToken: String?,
        userId: String,
        telephone: String?,
        ntspUserId: String?,
        expiresAtEpochSeconds: Int?
    ) {
        self.sdkToken = sdkToken
        self.sdkRefreshToken = sdkRefreshToken
        self.userId = userId
        self.telephone = telephone
        self.ntspUserId = ntspUserId
        self.expiresAtEpochSeconds = expiresAtEpochSeconds
    }
}

public struct CloudVehicleRecord {
    public let vin: String
    public let raw: [String: Any]

    public init(vin: String, raw: [String: Any]) {
        self.vin = vin
        self.raw = raw
    }
}

public struct CloudSnapshot {
    public let raw: [String: Any]

    public init(raw: [String: Any]) {
        self.raw = raw
    }
}

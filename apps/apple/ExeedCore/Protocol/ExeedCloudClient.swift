import Foundation

/// Transport-agnostic read-only client for the eApp gateway and NTSP/TSP
/// realtime-status endpoint. It never performs write operations.
public final class ExeedCloudClient {
    public static let pathVehList = "/user/app/user/v1/veh/list"
    public static let pathSdkRefresh = "/user/app/user/v1/sdk/refreshToken"
    public static let pathTspStatus = "/eAppData/vehicleRealtimeData/getVehicleConditionData"

    private let config: ExeedProtocolConfig
    private let transport: ProtocolTransport
    private let environment: ProtocolEnvironment

    public init(
        config: ExeedProtocolConfig,
        transport: ProtocolTransport,
        environment: ProtocolEnvironment = SystemProtocolEnvironment()
    ) {
        self.config = config
        self.transport = transport
        self.environment = environment
    }

    public func fetchVehicles(eappToken: String) async throws -> [CloudVehicleRecord] {
        let body = try await eappCall(eappToken: eappToken, apiCode: Self.pathVehList, bodyJson: "{}")
        let list: [[String: Any]]
        if let array = body as? [[String: Any]] {
            list = array
        } else if let object = body as? [String: Any] {
            list = object["vehList"] as? [[String: Any]] ?? []
        } else {
            throw invalidResponse("eApp vehicle list body is missing")
        }

        var records: [CloudVehicleRecord] = []
        for item in list {
            guard let vin = stringValue(item["vin"]) ?? stringValue(item["VIN"]) else {
                continue
            }
            records.append(CloudVehicleRecord(vin: vin, raw: item))
        }
        return records
    }

    public func refreshSdkSession(eappToken: String) async throws -> SdkSession {
        let body = try await eappCall(eappToken: eappToken, apiCode: Self.pathSdkRefresh, bodyJson: "{}")
        guard let payload = body as? [String: Any] else {
            throw invalidResponse("SDK refresh body is missing")
        }
        guard let sdkToken = stringValue(payload["sdk_token"]) else {
            throw invalidResponse("sdk_token is missing")
        }
        return SdkSession(
            sdkToken: sdkToken,
            sdkRefreshToken: stringValue(payload["sdk_refresh_token"]),
            userId: stringValue(payload["userId"]) ?? "",
            telephone: stringValue(payload["telephone"]),
            ntspUserId: stringValue(payload["ntspUserId"]),
            expiresAtEpochSeconds: TokenTools.jwtExpiryEpochSeconds(sdkToken)
        )
    }

    public func fetchStatus(vin: String, userId: String, sdkToken: String) async throws -> CloudSnapshot {
        try validateTspConfig()
        let accessToken = TokenTools.normalizeToken(sdkToken)
        guard !accessToken.isEmpty else {
            throw authError(code: "missing_sdk_token", message: "sdk_token is missing")
        }

        let dataJson = try jsonString(["vin": vin])
        let timestamp = String(environment.nowMillis())
        let nonce = environment.randomHex(byteCount: 16)
        let requestId = environment.randomAlphanumeric(length: 32)
        let sign = ExeedSigning.tspSign(
            appId: config.tspAppId,
            data: dataJson,
            requestId: requestId,
            version: config.tspVersion,
            secret: config.tspSecret,
            nonce: nonce,
            timestamp: timestamp
        )
        let payload = try jsonString([
            "appId": config.tspAppId,
            "data": dataJson,
            "requestId": requestId,
            "version": config.tspVersion,
            "sign": sign,
        ])
        let headers = [
            "Content-Type": "application/json; charset=UTF8",
            "timestamp": timestamp,
            "nonce": nonce,
            "userId": userId,
            "access_token": accessToken,
        ]
        let url = trimmedBaseURL(config.tspBaseUrl) + Self.pathTspStatus
        let response = try await transport.send(
            ProtocolRequest(method: "POST", url: url, headers: headers, body: payload)
        )
        let root = try parseEnvelope(response, label: "TSP")
        let code = stringValue(root["resultCode"]) ?? ""
        if !successCodes.contains(code) {
            if tspAuthCodes.contains(code) {
                throw ProtocolError(kind: .auth, code: code, message: "TSP authentication failed (\(code))")
            }
            throw ProtocolError(kind: .api, code: code, message: "TSP API failed (\(code))")
        }
        try ensureHttpSuccess(response, label: "TSP")

        guard let status = try decodeEmbedded(root, key: "data") as? [String: Any] else {
            throw invalidResponse("TSP status payload is missing")
        }
        return CloudSnapshot(raw: status)
    }

    private func eappCall(eappToken: String, apiCode: String, bodyJson: String) async throws -> Any? {
        try validateEappConfig()
        let token = TokenTools.normalizeToken(eappToken)
        guard !token.isEmpty else {
            throw authError(code: "missing_eapp_token", message: "eApp token is missing")
        }

        let timestamp = environment.eappTimestamp()
        let randomstr = environment.randomHex(byteCount: 16)
        let transactionId = environment.eappTransactionId(appId: config.eappAppId)
        let sign = ExeedSigning.eAppSign(
            params: [
                "apiCode": apiCode,
                "appId": config.eappAppId,
                "randomstr": randomstr,
                "timestamp": timestamp,
                "transationid": transactionId,
            ],
            secret: config.eappSecret
        )
        let payload = try jsonString([
            "randomstr": randomstr,
            "apiCode": apiCode,
            "appId": config.eappAppId,
            "sign": sign,
            "transationid": transactionId,
            "body": bodyJson,
            "timestamp": timestamp,
        ])
        let headers = [
            "Content-Type": "application/json; charset=utf-8",
            "Authorization": "Bearer \(token)",
            "terminal-type": config.eappTerminalType,
            "enterpriseIdentity": config.eappEnterpriseIdentity,
            "source": config.eappSource,
            "app-version": config.eappAppVersion,
        ]
        let url = trimmedBaseURL(config.eappBaseUrl) + apiCode
        let response = try await transport.send(
            ProtocolRequest(method: "POST", url: url, headers: headers, body: payload)
        )
        let root = try parseEnvelope(response, label: "eApp")
        let code = stringValue(root["errorCode"]) ?? stringValue(root["code"]) ?? ""
        if !successCodes.contains(code) {
            if eappAuthCodes.contains(code) {
                throw ProtocolError(kind: .auth, code: code, message: "eApp authentication failed (\(code))")
            }
            throw ProtocolError(kind: .api, code: code, message: "eApp API failed (\(code))")
        }
        try ensureHttpSuccess(response, label: "eApp")
        return try decodeEmbedded(root, key: "body")
    }

    private func parseEnvelope(_ response: ProtocolResponse, label: String) throws -> [String: Any] {
        if let object = try? JSONSerialization.jsonObject(with: Data(response.body.utf8)) as? [String: Any] {
            return object
        }
        if !(200...299).contains(response.statusCode) {
            throw ProtocolError(
                kind: .http,
                code: String(response.statusCode),
                message: "\(label) returned HTTP \(response.statusCode)"
            )
        }
        throw invalidResponse("\(label) response is not valid JSON")
    }

    private func decodeEmbedded(_ root: [String: Any], key: String) throws -> Any? {
        guard let value = root[key], !(value is NSNull) else {
            return nil
        }
        guard let text = value as? String else {
            return value
        }
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            return nil
        }
        guard let embedded = try? JSONSerialization.jsonObject(
            with: Data(trimmed.utf8),
            options: [.fragmentsAllowed]
        ) else {
            throw invalidResponse("\(key) is not valid JSON")
        }
        return embedded
    }

    private func jsonString(_ object: Any) throws -> String {
        do {
            let data = try JSONSerialization.data(
                withJSONObject: object,
                options: [.sortedKeys, .withoutEscapingSlashes]
            )
            return String(decoding: data, as: UTF8.self)
        } catch {
            throw invalidResponse("JSON encoding failed")
        }
    }

    private func stringValue(_ value: Any?) -> String? {
        if let string = value as? String {
            return string
        }
        if let number = value as? NSNumber {
            return number.stringValue
        }
        return nil
    }

    private func validateEappConfig() throws {
        if config.eappBaseUrl.isEmpty || config.eappAppId.isEmpty || config.eappSecret.isEmpty {
            throw ProtocolError(
                kind: .configuration,
                code: "eapp_config",
                message: "eApp protocol configuration is incomplete"
            )
        }
    }

    private func validateTspConfig() throws {
        if config.tspBaseUrl.isEmpty || config.tspAppId.isEmpty || config.tspSecret.isEmpty {
            throw ProtocolError(
                kind: .configuration,
                code: "tsp_config",
                message: "TSP protocol configuration is incomplete"
            )
        }
    }

    private func ensureHttpSuccess(_ response: ProtocolResponse, label: String) throws {
        guard (200...299).contains(response.statusCode) else {
            throw ProtocolError(
                kind: .http,
                code: String(response.statusCode),
                message: "\(label) returned HTTP \(response.statusCode)"
            )
        }
    }

    private func trimmedBaseURL(_ value: String) -> String {
        value.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
    }

    private func authError(code: String, message: String) -> ProtocolError {
        ProtocolError(kind: .auth, code: code, message: message)
    }

    private func invalidResponse(_ message: String) -> ProtocolError {
        ProtocolError(kind: .invalidResponse, code: nil, message: message)
    }

    private let successCodes: Set<String> = ["", "0", "200"]
    private let eappAuthCodes: Set<String> = ["401", "999", "1001", "A00002"]
    private let tspAuthCodes: Set<String> = ["999", "1001"]
}

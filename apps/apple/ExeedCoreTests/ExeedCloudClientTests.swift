import XCTest
@testable import ExeedCore

final class ExeedCloudClientTests: XCTestCase {
    private var requestVectors: [String: Any]!
    private var responses: [String: Any]!

    private let config = ExeedProtocolConfig(
        eappAppId: "test-eapp-app",
        eappSecret: "test-eapp-secret",
        tspAppId: "test-tsp-app",
        tspSecret: "test-tsp-secret",
        eappBaseUrl: "https://eapp.test",
        tspBaseUrl: "https://tsp.test"
    )

    override func setUpWithError() throws {
        requestVectors = try loadProtocolJSON("vectors/request-vectors.json")
        responses = try loadProtocolJSON("fixtures/cloud-responses.json")
    }

    func testFetchVehiclesBuildsRequestFromSharedVector() async throws {
        let vector = try XCTUnwrap((requestVectors["eapp"] as? [[String: Any]])?.first)
        let transport = FakeTransport(response: ok("eappVehicleList"))
        let environment = FakeEnvironment(
            timestamp: vector["timestamp"] as! String,
            transactionId: vector["transactionId"] as! String,
            hex: vector["randomstr"] as! String
        )
        let client = ExeedCloudClient(config: config, transport: transport, environment: environment)

        let vehicles = try await client.fetchVehicles(eappToken: vector["eappToken"] as! String)

        XCTAssertEqual(vehicles.map(\.vin), ["LSAMPLE0000000001", "LSAMPLE0000000002"])
        let request = try XCTUnwrap(transport.lastRequest)
        XCTAssertEqual(request.method, "POST")
        XCTAssertEqual(request.url, "https://eapp.test/user/app/user/v1/veh/list")
        let expectedHeaders = try XCTUnwrap(vector["expectedHeaders"] as? [String: String])
        for (key, value) in expectedHeaders {
            XCTAssertEqual(request.headers[key], value)
        }
        try assertBody(request, matches: vector["expectedBody"])
    }

    func testVehicleListAcceptsObjectEnvelopeAndCodeField() async throws {
        let transport = FakeTransport(response: ok("eappVehicleListObject"))
        let client = ExeedCloudClient(config: config, transport: transport, environment: FakeEnvironment())

        let vehicles = try await client.fetchVehicles(eappToken: "test-eapp-token")

        XCTAssertEqual(vehicles.map(\.vin), ["LSAMPLE0000000001"])
    }

    func testRefreshSdkSessionParsesExpiryAndMetadata() async throws {
        let transport = FakeTransport(response: ok("eappSdkRefresh"))
        let client = ExeedCloudClient(config: config, transport: transport, environment: FakeEnvironment())

        let session = try await client.refreshSdkSession(eappToken: "test-eapp-token")

        let fixture = try XCTUnwrap(responses["eappSdkRefresh"] as? [String: Any])
        let payload = try XCTUnwrap(
            JSONSerialization.jsonObject(with: Data((fixture["body"] as! String).utf8)) as? [String: Any]
        )
        XCTAssertEqual(session.sdkToken, payload["sdk_token"] as? String)
        XCTAssertEqual(session.sdkRefreshToken, payload["sdk_refresh_token"] as? String)
        XCTAssertEqual(session.userId, "test-user")
        XCTAssertEqual(session.telephone, "13800000000")
        XCTAssertEqual(session.ntspUserId, "test-ntsp-user")
        XCTAssertEqual(session.expiresAtEpochSeconds, (fixture["expectedSdkExp"] as? NSNumber)?.intValue)
    }

    func testFetchStatusBuildsRequestFromSharedVector() async throws {
        let vector = try XCTUnwrap((requestVectors["tsp"] as? [[String: Any]])?.first)
        let transport = FakeTransport(response: ok("tspStatus"))
        let environment = FakeEnvironment(
            hex: vector["nonce"] as! String,
            alphanumeric: vector["requestId"] as! String,
            millis: Int64(vector["timestamp"] as! String)!
        )
        let client = ExeedCloudClient(config: config, transport: transport, environment: environment)

        let snapshot = try await client.fetchStatus(
            vin: vector["vin"] as! String,
            userId: vector["userId"] as! String,
            sdkToken: vector["accessToken"] as! String
        )

        XCTAssertEqual(snapshot.raw["electricitySurplus"] as? String, "71")
        XCTAssertEqual(snapshot.raw["online"] as? String, "1")
        let request = try XCTUnwrap(transport.lastRequest)
        XCTAssertEqual(request.url, "https://tsp.test/eAppData/vehicleRealtimeData/getVehicleConditionData")
        let expectedHeaders = try XCTUnwrap(vector["expectedHeaders"] as? [String: String])
        for (key, value) in expectedHeaders {
            XCTAssertEqual(request.headers[key], value)
        }
        try assertBody(request, matches: vector["expectedBody"])
    }

    func testStatusAcceptsInlineObjectData() async throws {
        let transport = FakeTransport(response: ok("tspObjectData"))
        let client = ExeedCloudClient(config: config, transport: transport, environment: FakeEnvironment())

        let snapshot = try await client.fetchStatus(
            vin: "LSAMPLE0000000001",
            userId: "test-user",
            sdkToken: "test-sdk-token"
        )

        XCTAssertEqual(snapshot.raw["online"] as? String, "0")
    }

    func testMapsAuthenticationApiAndInvalidFailures() async throws {
        let authClient = ExeedCloudClient(
            config: config,
            transport: FakeTransport(response: ok("eappAuthError")),
            environment: FakeEnvironment()
        )
        await assertError(.auth, code: "401") {
            _ = try await authClient.fetchVehicles(eappToken: "test-eapp-token")
        }

        let apiClient = ExeedCloudClient(
            config: config,
            transport: FakeTransport(response: ok("eappApiError")),
            environment: FakeEnvironment()
        )
        await assertError(.api, code: "500") {
            _ = try await apiClient.fetchVehicles(eappToken: "test-eapp-token")
        }

        let invalidClient = ExeedCloudClient(
            config: config,
            transport: FakeTransport(response: ok("eappInvalidBody")),
            environment: FakeEnvironment()
        )
        await assertError(.invalidResponse) {
            _ = try await invalidClient.fetchVehicles(eappToken: "test-eapp-token")
        }

        let tspAuthClient = ExeedCloudClient(
            config: config,
            transport: FakeTransport(response: ok("tspAuthError")),
            environment: FakeEnvironment()
        )
        await assertError(.auth, code: "999") {
            _ = try await tspAuthClient.fetchStatus(
                vin: "LSAMPLE0000000001",
                userId: "test-user",
                sdkToken: "test-sdk-token"
            )
        }
    }

    func testRejectsMissingTokenMissingConfigAndHttpError() async throws {
        let transport = FakeTransport(response: ProtocolResponse(statusCode: 200, body: "{}"))
        let client = ExeedCloudClient(config: config, transport: transport, environment: FakeEnvironment())
        await assertError(.auth, code: "missing_eapp_token") {
            _ = try await client.fetchVehicles(eappToken: "   ")
        }
        await assertError(.auth, code: "missing_sdk_token") {
            _ = try await client.fetchStatus(
                vin: "LSAMPLE0000000001",
                userId: "test-user",
                sdkToken: ""
            )
        }

        let incomplete = ExeedCloudClient(
            config: ExeedProtocolConfig(
                eappAppId: "test-eapp-app",
                eappSecret: "",
                tspAppId: "test-tsp-app",
                tspSecret: "test-tsp-secret",
                eappBaseUrl: "https://eapp.test",
                tspBaseUrl: "https://tsp.test"
            ),
            transport: transport,
            environment: FakeEnvironment()
        )
        await assertError(.configuration) {
            _ = try await incomplete.fetchVehicles(eappToken: "test-eapp-token")
        }

        let httpClient = ExeedCloudClient(
            config: config,
            transport: FakeTransport(response: ProtocolResponse(statusCode: 502, body: "<html>bad gateway</html>")),
            environment: FakeEnvironment()
        )
        await assertError(.http, code: "502") {
            _ = try await httpClient.fetchVehicles(eappToken: "test-eapp-token")
        }
    }

    private func ok(_ key: String) -> ProtocolResponse {
        let object = responses[key] as! [String: Any]
        let data = try! JSONSerialization.data(withJSONObject: object)
        return ProtocolResponse(statusCode: 200, body: String(decoding: data, as: UTF8.self))
    }

    private func assertBody(_ request: ProtocolRequest, matches expected: Any?) throws {
        let expectedBody = try XCTUnwrap(expected as? [String: String])
        let body = try XCTUnwrap(request.body)
        let actual = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(body.utf8)) as? [String: Any])
        XCTAssertEqual(Set(actual.keys), Set(expectedBody.keys))
        for (key, value) in expectedBody {
            XCTAssertEqual(actual[key] as? String, value)
        }
    }

    private func assertError(
        _ kind: ProtocolErrorKind,
        code: String? = nil,
        _ operation: @escaping () async throws -> Void,
        file: StaticString = #filePath,
        line: UInt = #line
    ) async {
        do {
            try await operation()
            XCTFail("Expected ProtocolError", file: file, line: line)
        } catch let error as ProtocolError {
            XCTAssertEqual(error.kind, kind, file: file, line: line)
            if let code {
                XCTAssertEqual(error.code, code, file: file, line: line)
            }
        } catch {
            XCTFail("Unexpected error: \(error)", file: file, line: line)
        }
    }

    private func loadProtocolJSON(_ relativePath: String) throws -> [String: Any] {
        let repoRoot = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
        let url = repoRoot
            .appendingPathComponent("protocol")
            .appendingPathComponent(relativePath)
        let data = try Data(contentsOf: url)
        return try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
    }

    private final class FakeTransport: ProtocolTransport {
        let response: ProtocolResponse
        var lastRequest: ProtocolRequest?

        init(response: ProtocolResponse) {
            self.response = response
        }

        func send(_ request: ProtocolRequest) async throws -> ProtocolResponse {
            lastRequest = request
            return response
        }
    }

    private struct FakeEnvironment: ProtocolEnvironment {
        var timestamp = "20261216123001234"
        var transactionId = "test-eapp-app202612161230010000001"
        var hex = "0123456789abcdef0123456789abcdef"
        var alphanumeric = "0123456789abcdef0123456789abcdef"
        var millis: Int64 = 1796500000000

        func eappTimestamp() -> String {
            timestamp
        }

        func eappTransactionId(appId: String) -> String {
            transactionId
        }

        func randomHex(byteCount: Int) -> String {
            hex
        }

        func randomAlphanumeric(length: Int) -> String {
            alphanumeric
        }

        func nowMillis() -> Int64 {
            millis
        }
    }
}

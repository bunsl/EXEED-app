import XCTest
@testable import ExeedCore

final class ProtocolCoreTests: XCTestCase {
    private let token =
        "eyJhbGciOiJub25lIiwidHlwIjoiSldUIn0." +
        "eyJleHAiOjE3OTY1MDAwMDAsInN1YiI6InRlc3Qtc2Vzc2lvbiJ9.test-signature"

    func testEappSignatureMatchesSharedVector() {
        let params = [
            "apiCode": "/user/app/user/v1/veh/list",
            "appId": "test-eapp-app",
            "randomstr": "0123456789abcdef0123456789abcdef",
            "timestamp": "20261216123001234",
            "transationid": "test-eapp-app202612161230010000001",
        ]

        XCTAssertEqual(
            ExeedSigning.eAppSign(params: params, secret: "test-eapp-secret"),
            "EM0+L0YGC1HM0//56WYEGAKXGSUK0FPPQMQW/XDQIH0="
        )
    }

    func testTspSignaturesMatchSharedVectors() {
        XCTAssertEqual(
            ExeedSigning.tspSign(
                appId: "test-tsp-app",
                data: "{\"vin\":\"LSAMPLE0000000001\"}",
                requestId: "0123456789abcdef0123456789abcdef",
                version: "0100",
                secret: "test-tsp-secret",
                nonce: "abcdef0123456789abcdef0123456789",
                timestamp: "1796500000000"
            ),
            "JQVPKEKR789B0AAMF+JYN17O6V9QNPSTKMOQIPYBPOQ="
        )
        XCTAssertEqual(
            ExeedSigning.tspSign(
                appId: "test-tsp-app",
                data: "{\"vin\":\"LSAMPLE0000000002\"}",
                requestId: "fedcba9876543210fedcba9876543210",
                version: "0100",
                secret: "test-tsp-secret",
                nonce: "0123456789abcdef0123456789abcdef",
                timestamp: "1796500001000"
            ),
            "1HKC3T691PLL4NF/SJBFSNWOVRK1RLJ8OBFORQIINQW="
        )
    }

    func testTokenNormalization() {
        XCTAssertEqual(TokenTools.normalizeToken(token), token)
        XCTAssertEqual(TokenTools.normalizeToken("Bearer \(token)"), token)
        XCTAssertEqual(TokenTools.normalizeToken(" \"Bearer  \(token) \" "), token)
        XCTAssertEqual(TokenTools.normalizeToken(nil), "")
    }

    func testJwtExpiryParsing() {
        XCTAssertEqual(TokenTools.jwtExpiryEpochSeconds(token), 1796500000)
        XCTAssertEqual(TokenTools.jwtExpiryEpochSeconds("Bearer \(token)"), 1796500000)
        XCTAssertEqual(TokenTools.jwtExpiryEpochSeconds("NTSP\(token)"), 1796500000)
        XCTAssertNil(TokenTools.jwtExpiryEpochSeconds("not-a-jwt"))

        let noExpiry =
            "eyJhbGciOiJub25lIiwidHlwIjoiSldUIn0.eyJzdWIiOiJuby1leHAifQ.test-signature"
        XCTAssertNil(TokenTools.jwtExpiryEpochSeconds(noExpiry))
    }

    func testRefreshDecisionUsesExpiryMargin() {
        XCTAssertFalse(TokenTools.needsRefresh(token, nowEpochSeconds: 1796496000))
        XCTAssertTrue(TokenTools.needsRefresh(token, nowEpochSeconds: 1796496400))
        XCTAssertTrue(TokenTools.needsRefresh("missing-expiry", nowEpochSeconds: 0))
        XCTAssertTrue(TokenTools.needsRefresh(nil, nowEpochSeconds: 0))
    }
}

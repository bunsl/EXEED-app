import XCTest
@testable import ExeedCore

final class VehicleFormattingTests: XCTestCase {
    private let now = ISO8601DateFormatter().date(from: "2026-12-16T05:00:00Z")!

    func testRelativeTimes() {
        XCTAssertEqual(VehicleFormatting.relativeTime("2026-12-16T04:59:40Z", now: now), "刚刚")
        XCTAssertEqual(VehicleFormatting.relativeTime("2026-12-16T04:45:00Z", now: now), "15 分钟前")
        XCTAssertEqual(VehicleFormatting.relativeTime("2026-12-16T02:00:00Z", now: now), "3 小时前")
        XCTAssertEqual(VehicleFormatting.relativeTime("2026-12-14T05:00:00Z", now: now), "2 天前")
        XCTAssertEqual(VehicleFormatting.relativeTime("not-a-date", now: now), "--")
    }

    func testNumbersAndUnits() {
        XCTAssertEqual(VehicleFormatting.number(1180), "1,180")
        XCTAssertEqual(VehicleFormatting.kpaToBar(240.0), "2.4")
        XCTAssertEqual(VehicleFormatting.compactNumber(24.0), "24")
        XCTAssertEqual(VehicleFormatting.compactNumber(29.5), "29.5")
    }
}

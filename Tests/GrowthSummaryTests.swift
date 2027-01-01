import Foundation
import XCTest
@testable import BabyCare

final class GrowthSummaryTests: XCTestCase {
    private func makeDate(_ day: Int) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Shanghai") ?? TimeZone.current
        return calendar.date(from: DateComponents(year: 2025, month: 6, day: day, hour: 9))!
    }

    func testLatestValuePerMetricComesFromTheNewestRecordThatHasIt() {
        let babyID = UUID()
        let olderFull = GrowthRecord(
            babyID: babyID,
            date: makeDate(1),
            heightCM: 50,
            weightKG: 3.2,
            headCircumferenceCM: 34
        )
        let newerHeightOnly = GrowthRecord(
            babyID: babyID,
            date: makeDate(10),
            heightCM: 60
        )
        let middleWeightOnly = GrowthRecord(
            babyID: babyID,
            date: makeDate(5),
            weightKG: 5.5
        )
        let newestHeadOnly = GrowthRecord(
            babyID: babyID,
            date: makeDate(12),
            headCircumferenceCM: 40
        )

        let summary = GrowthSummary(
            records: [olderFull, middleWeightOnly, newestHeadOnly, newerHeightOnly]
        )

        XCTAssertEqual(summary.height, GrowthMeasurement(value: 60, date: makeDate(10)))
        XCTAssertEqual(summary.weight, GrowthMeasurement(value: 5.5, date: makeDate(5)))
        XCTAssertEqual(summary.headCircumference, GrowthMeasurement(value: 40, date: makeDate(12)))
        XCTAssertEqual(summary.recordCount, 4)
        XCTAssertEqual(summary.latestDate, makeDate(12))
        XCTAssertFalse(summary.isEmpty)
        XCTAssertEqual(summary.measurement(for: .weight), summary.weight)
    }

    func testEmptySummaryIsEmpty() {
        let summary = GrowthSummary(records: [])

        XCTAssertTrue(summary.isEmpty)
        XCTAssertEqual(summary.recordCount, 0)
        XCTAssertNil(summary.height)
        XCTAssertNil(summary.weight)
        XCTAssertNil(summary.headCircumference)
        XCTAssertNil(summary.latestDate)
    }
}

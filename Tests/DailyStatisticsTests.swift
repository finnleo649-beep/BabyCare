import Foundation
import XCTest
@testable import BabyCare

final class DailyStatisticsTests: XCTestCase {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Shanghai") ?? TimeZone.current
        return calendar
    }

    private func makeDate(
        _ year: Int,
        _ month: Int,
        _ day: Int,
        hour: Int = 0,
        minute: Int = 0,
        second: Int = 0
    ) -> Date {
        let components = DateComponents(
            timeZone: calendar.timeZone,
            year: year,
            month: month,
            day: day,
            hour: hour,
            minute: minute,
            second: second
        )
        return calendar.date(from: components)!
    }

    private func feeding(at date: Date, babyID: UUID) -> FeedingRecord {
        FeedingRecord(
            babyID: babyID,
            type: .breast,
            date: date,
            durationMinutes: 15
        )
    }

    func testTodayFeedingUsesCalendarDayNotRolling24Hours() {
        let babyID = UUID()
        let lateYesterday = feeding(at: makeDate(2025, 6, 14, hour: 23, minute: 59), babyID: babyID)
        let midnight = feeding(at: makeDate(2025, 6, 15, hour: 0, minute: 0), babyID: babyID)
        let morning = feeding(at: makeDate(2025, 6, 15, hour: 9, minute: 30), babyID: babyID)
        let tomorrow = feeding(at: makeDate(2025, 6, 16, hour: 0, minute: 0), babyID: babyID)

        let result = DailyStatistics.feedingRecords(
            on: makeDate(2025, 6, 15, hour: 12),
            from: [lateYesterday, morning, tomorrow, midnight],
            calendar: calendar
        )

        XCTAssertEqual(result.map(\.id), [morning.id, midnight.id])
        XCTAssertFalse(result.contains { $0.id == lateYesterday.id })
        XCTAssertFalse(result.contains { $0.id == tomorrow.id })
    }

    func testLatestFeedingLooksAcrossDayBoundaries() {
        let babyID = UUID()
        let older = feeding(at: makeDate(2025, 6, 13, hour: 20), babyID: babyID)
        let latest = feeding(at: makeDate(2025, 6, 14, hour: 23, minute: 55), babyID: babyID)
        let middle = feeding(at: makeDate(2025, 6, 14, hour: 8), babyID: babyID)

        let result = DailyStatistics.latestFeeding(from: [older, middle, latest])

        XCTAssertEqual(result?.id, latest.id)
    }

    func testOvernightSleepIsSplitAtMidnight() {
        let record = SleepRecord(
            babyID: UUID(),
            startDate: makeDate(2025, 6, 14, hour: 22, minute: 30),
            endDate: makeDate(2025, 6, 15, hour: 6, minute: 30)
        )
        let now = makeDate(2025, 6, 15, hour: 12)

        let today = DailyStatistics.sleepDuration(
            on: now,
            records: [record],
            now: now,
            calendar: calendar
        )
        let yesterday = DailyStatistics.sleepDuration(
            on: makeDate(2025, 6, 14, hour: 12),
            records: [record],
            now: now,
            calendar: calendar
        )

        XCTAssertEqual(today, 6.5 * 3600, accuracy: 0.01)
        XCTAssertEqual(yesterday, 1.5 * 3600, accuracy: 0.01)
    }

    func testOngoingSleepCountsOnlyUpToNow() {
        let start = makeDate(2025, 6, 15, hour: 9)
        let now = makeDate(2025, 6, 15, hour: 11, minute: 15)
        let record = SleepRecord(babyID: UUID(), startDate: start, endDate: nil)

        let total = DailyStatistics.sleepDuration(
            on: now,
            records: [record],
            now: now,
            calendar: calendar
        )
        let sessions = DailyStatistics.sleepSessionsTouching(
            day: now,
            records: [record],
            now: now,
            calendar: calendar
        )

        XCTAssertEqual(total, 2.25 * 3600, accuracy: 0.01)
        XCTAssertEqual(record.duration(at: now), 2.25 * 3600, accuracy: 0.01)
        XCTAssertEqual(sessions.map(\.id), [record.id])
    }

    func testOngoingSleepCrossingMidnightIsSplitBetweenDays() {
        let record = SleepRecord(
            babyID: UUID(),
            startDate: makeDate(2025, 6, 14, hour: 23, minute: 30),
            endDate: nil
        )
        let now = makeDate(2025, 6, 15, hour: 1, minute: 15)

        let today = DailyStatistics.sleepDuration(
            on: now,
            records: [record],
            now: now,
            calendar: calendar
        )
        let yesterday = DailyStatistics.sleepDuration(
            on: makeDate(2025, 6, 14, hour: 12),
            records: [record],
            now: now,
            calendar: calendar
        )

        XCTAssertEqual(today, 1.25 * 3600, accuracy: 0.01)
        XCTAssertEqual(yesterday, 0.5 * 3600, accuracy: 0.01)
    }

    func testMultipleSessionsAreSummedAndClippedToTheDay() {
        let babyID = UUID()
        let previousNight = SleepRecord(
            babyID: babyID,
            startDate: makeDate(2025, 6, 14, hour: 23),
            endDate: makeDate(2025, 6, 15, hour: 2, minute: 30)
        )
        let morning = SleepRecord(
            babyID: babyID,
            startDate: makeDate(2025, 6, 15, hour: 3),
            endDate: makeDate(2025, 6, 15, hour: 5, minute: 30)
        )
        let midday = SleepRecord(
            babyID: babyID,
            startDate: makeDate(2025, 6, 15, hour: 10),
            endDate: makeDate(2025, 6, 15, hour: 11)
        )
        let later = SleepRecord(
            babyID: babyID,
            startDate: makeDate(2025, 6, 15, hour: 20),
            endDate: makeDate(2025, 6, 15, hour: 21)
        )
        let now = makeDate(2025, 6, 15, hour: 12)
        let records = [previousNight, morning, midday, later]

        let today = DailyStatistics.sleepDuration(
            on: now,
            records: records,
            now: now,
            calendar: calendar
        )
        let sessions = DailyStatistics.sleepSessionsTouching(
            day: now,
            records: records,
            now: now,
            calendar: calendar
        )

        XCTAssertEqual(today, 6 * 3600, accuracy: 0.01)
        XCTAssertEqual(sessions.count, 3)
        XCTAssertFalse(sessions.contains { $0.id == later.id })
    }

    func testFutureDayHasNoSleepYet() {
        let now = makeDate(2025, 6, 15, hour: 12)
        let record = SleepRecord(
            babyID: UUID(),
            startDate: makeDate(2025, 6, 15, hour: 13),
            endDate: makeDate(2025, 6, 15, hour: 14)
        )

        let duration = DailyStatistics.sleepDuration(
            on: makeDate(2025, 6, 16, hour: 12),
            records: [record],
            now: now,
            calendar: calendar
        )

        XCTAssertEqual(duration, 0, accuracy: 0.001)
    }

    func testDurationTextFormatting() {
        XCTAssertEqual(DurationText.long(0), "0分钟")
        XCTAssertEqual(DurationText.long(30), "不足1分钟")
        XCTAssertEqual(DurationText.long(3600), "1小时")
        XCTAssertEqual(DurationText.long(4500), "1小时15分钟")
        XCTAssertEqual(DurationText.short(4500), "1小时15分")
    }
}

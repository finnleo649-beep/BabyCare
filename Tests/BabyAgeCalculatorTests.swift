import Foundation
import XCTest
@testable import BabyCare

final class BabyAgeCalculatorTests: XCTestCase {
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
        minute: Int = 0
    ) -> Date {
        let components = DateComponents(
            timeZone: calendar.timeZone,
            year: year,
            month: month,
            day: day,
            hour: hour,
            minute: minute
        )
        return calendar.date(from: components)!
    }

    private func calendar(in timeZoneIdentifier: String) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: timeZoneIdentifier) ?? TimeZone.current
        return calendar
    }

    func testSameCalendarDayIsZeroDaysEvenWhenTimesDiffer() {
        let birth = makeDate(2025, 6, 15, hour: 23, minute: 30)
        let now = makeDate(2025, 6, 15, hour: 23, minute: 45)

        let age = BabyAgeCalculator.age(from: birth, to: now, calendar: calendar)

        XCTAssertEqual(age, BabyAge(months: 0, days: 0))
        XCTAssertEqual(age?.formatted, "0天")
    }

    func testMidnightCountsAsANewCalendarDay() {
        let birth = makeDate(2025, 6, 15, hour: 23, minute: 30)
        let now = makeDate(2025, 6, 16, hour: 0, minute: 5)

        let age = BabyAgeCalculator.age(from: birth, to: now, calendar: calendar)

        XCTAssertEqual(age, BabyAge(months: 0, days: 1))
        XCTAssertEqual(age?.formatted, "1天")
    }

    func testCompletedMonthsPlusRemainingDays() {
        let birth = makeDate(2025, 1, 15)
        let now = makeDate(2025, 3, 20)

        let age = BabyAgeCalculator.age(from: birth, to: now, calendar: calendar)

        XCTAssertEqual(age, BabyAge(months: 2, days: 5))
        XCTAssertEqual(age?.formatted, "2个月5天")
    }

    func testWholeMonthUsesMonthFormatting() {
        let birth = makeDate(2025, 1, 15)
        let now = makeDate(2025, 4, 15)

        let age = BabyAgeCalculator.age(from: birth, to: now, calendar: calendar)

        XCTAssertEqual(age, BabyAge(months: 3, days: 0))
        XCTAssertEqual(age?.formatted, "3个月")
    }

    func testMonthEndIsClampedToTheLastDayOfAShorterMonth() {
        let birth = makeDate(2024, 1, 31)

        let leapDayAge = BabyAgeCalculator.age(
            from: birth,
            to: makeDate(2024, 2, 29),
            calendar: calendar
        )
        let nextDayAge = BabyAgeCalculator.age(
            from: birth,
            to: makeDate(2024, 3, 1),
            calendar: calendar
        )

        XCTAssertEqual(leapDayAge, BabyAge(months: 1, days: 0))
        XCTAssertEqual(nextDayAge, BabyAge(months: 1, days: 1))
    }

    func testDateBeforeBirthReturnsNil() {
        let birth = makeDate(2025, 6, 15)
        let earlier = makeDate(2025, 6, 14)

        XCTAssertNil(BabyAgeCalculator.age(from: birth, to: earlier, calendar: calendar))
    }

    func testDateOnlyKeepsTheSameCalendarDayAcrossTimeZones() {
        let tokyo = calendar(in: "Asia/Tokyo")
        let losAngeles = calendar(in: "America/Los_Angeles")
        let tokyoDate = tokyo.date(
            from: DateComponents(year: 2025, month: 6, day: 15, hour: 23, minute: 30)
        )!

        let canonical = DateOnly.canonical(fromLocalDate: tokyoDate, localCalendar: tokyo)

        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(secondsFromGMT: 0) ?? TimeZone.current
        let stored = utc.dateComponents([.year, .month, .day, .hour], from: canonical)
        XCTAssertEqual(stored.year, 2025)
        XCTAssertEqual(stored.month, 6)
        XCTAssertEqual(stored.day, 15)
        XCTAssertEqual(stored.hour, 12)

        let losAngelesDate = DateOnly.localDate(fromCanonical: canonical, localCalendar: losAngeles)
        let localParts = losAngeles.dateComponents([.year, .month, .day], from: losAngelesDate)
        XCTAssertEqual(localParts.year, 2025)
        XCTAssertEqual(localParts.month, 6)
        XCTAssertEqual(localParts.day, 15)

        let firstBirthday = losAngeles.date(
            from: DateComponents(year: 2026, month: 6, day: 15, hour: 8)
        )!
        let age = BabyAgeCalculator.age(
            from: losAngelesDate,
            to: firstBirthday,
            calendar: losAngeles
        )
        XCTAssertEqual(age, BabyAge(months: 12, days: 0))
    }

    func testDateOnlyTodayUsesTheLocalCalendarDayNearMidnight() {
        let tokyo = calendar(in: "Asia/Tokyo")
        let justAfterMidnight = tokyo.date(
            from: DateComponents(year: 2025, month: 6, day: 15, hour: 0, minute: 15)
        )!

        let canonical = DateOnly.today(now: justAfterMidnight, localCalendar: tokyo)
        let local = DateOnly.localDate(fromCanonical: canonical, localCalendar: tokyo)
        let parts = tokyo.dateComponents([.year, .month, .day], from: local)

        XCTAssertEqual(parts.year, 2025)
        XCTAssertEqual(parts.month, 6)
        XCTAssertEqual(parts.day, 15)
    }

    func testDateOnlyUsesGregorianDateFieldsWhenTheDeviceUsesAnotherCalendar() {
        var buddhist = Calendar(identifier: .buddhist)
        buddhist.timeZone = TimeZone(identifier: "Asia/Bangkok") ?? TimeZone.current
        let buddhistDate = buddhist.date(
            from: DateComponents(year: 2568, month: 6, day: 15, hour: 12)
        )!

        let canonical = DateOnly.canonical(
            fromLocalDate: buddhistDate,
            localCalendar: buddhist
        )

        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(secondsFromGMT: 0) ?? TimeZone.current
        let stored = utc.dateComponents([.year, .month, .day], from: canonical)
        XCTAssertEqual(stored.year, 2025)
        XCTAssertEqual(stored.month, 6)
        XCTAssertEqual(stored.day, 15)

        let local = DateOnly.localDate(fromCanonical: canonical, localCalendar: buddhist)
        let displayed = buddhist.dateComponents([.year, .month, .day], from: local)
        XCTAssertEqual(displayed.year, 2568)
        XCTAssertEqual(displayed.month, 6)
        XCTAssertEqual(displayed.day, 15)
    }
}

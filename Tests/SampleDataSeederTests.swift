import Foundation
import SwiftData
import XCTest
@testable import BabyCare

final class SampleDataSeederTests: XCTestCase {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Shanghai") ?? TimeZone.current
        return calendar
    }

    private var now: Date {
        let components = DateComponents(
            timeZone: calendar.timeZone,
            year: 2025,
            month: 6,
            day: 15,
            hour: 15,
            minute: 0
        )
        return calendar.date(from: components)!
    }

    func testFirstLaunchSeedsOneDemoBabyWithConsistentSampleRecords() throws {
        let container = try PersistenceController.makeContainer(inMemory: true)
        let context = ModelContext(container)

        let didSeed = try SampleDataSeeder.seedIfNeeded(
            in: context,
            now: now,
            calendar: calendar
        )

        XCTAssertTrue(didSeed)

        let profiles = try context.fetch(FetchDescriptor<BabyProfile>())
        let profile = try XCTUnwrap(profiles.first)
        XCTAssertEqual(profiles.count, 1)
        XCTAssertEqual(profile.name, "小糯米")
        XCTAssertEqual(profile.gender, .female)
        XCTAssertTrue(profile.isSample)

        let growth = try context.fetch(FetchDescriptor<GrowthRecord>())
        let feedings = try context.fetch(FetchDescriptor<FeedingRecord>())
        let sleeps = try context.fetch(FetchDescriptor<SleepRecord>())

        XCTAssertEqual(growth.count, 5)
        XCTAssertEqual(feedings.count, 12)
        XCTAssertEqual(sleeps.count, 4)

        XCTAssertTrue(
            growth.allSatisfy {
                $0.babyID == profile.id
                    && $0.isSample
                    && DateOnly.localDate(fromCanonical: $0.date, localCalendar: calendar) <= now
            }
        )
        XCTAssertTrue(feedings.allSatisfy { $0.babyID == profile.id && $0.isSample && $0.date <= now })
        XCTAssertTrue(
            sleeps.allSatisfy {
                $0.babyID == profile.id
                    && $0.isSample
                    && ($0.endDate.map { $0 <= now } ?? false)
                    && ($0.endDate ?? now) > $0.startDate
            }
        )
        XCTAssertFalse(sleeps.contains { $0.endDate == nil })

        let todayFeeds = DailyStatistics.feedingRecords(on: now, from: feedings, calendar: calendar)
        let todaySleep = DailyStatistics.sleepDuration(
            on: now,
            records: sleeps,
            now: now,
            calendar: calendar
        )

        XCTAssertEqual(todayFeeds.count, 3)
        XCTAssertEqual(todaySleep, 7.5 * 3600, accuracy: 0.5)
    }

    func testSeedingIsIdempotent() throws {
        let container = try PersistenceController.makeContainer(inMemory: true)
        let context = ModelContext(container)

        let firstSeed = try SampleDataSeeder.seedIfNeeded(
            in: context,
            now: now,
            calendar: calendar
        )
        let secondSeed = try SampleDataSeeder.seedIfNeeded(
            in: context,
            now: now,
            calendar: calendar
        )

        XCTAssertTrue(firstSeed)
        XCTAssertFalse(secondSeed)

        let profiles = try context.fetch(FetchDescriptor<BabyProfile>())
        let feedings = try context.fetch(FetchDescriptor<FeedingRecord>())
        let growth = try context.fetch(FetchDescriptor<GrowthRecord>())
        let sleeps = try context.fetch(FetchDescriptor<SleepRecord>())

        XCTAssertEqual(profiles.count, 1)
        XCTAssertEqual(feedings.count, 12)
        XCTAssertEqual(growth.count, 5)
        XCTAssertEqual(sleeps.count, 4)
    }

    func testClearingSampleRecordsKeepsProfileAndUserRecords() throws {
        let container = try PersistenceController.makeContainer(inMemory: true)
        let context = ModelContext(container)
        let seeded = try SampleDataSeeder.seedIfNeeded(
            in: context,
            now: now,
            calendar: calendar
        )
        XCTAssertTrue(seeded)

        let profile = try XCTUnwrap(try context.fetch(FetchDescriptor<BabyProfile>()).first)
        let realGrowth = GrowthRecord(
            babyID: profile.id,
            date: DateOnly.today(now: now, localCalendar: calendar),
            heightCM: 64.0,
            isSample: false
        )
        let realFeeding = FeedingRecord(
            babyID: profile.id,
            type: .formula,
            date: now,
            milkAmountML: 90,
            isSample: false
        )
        let realSleep = SleepRecord(
            babyID: profile.id,
            startDate: now.addingTimeInterval(-1800),
            endDate: now.addingTimeInterval(-600),
            isSample: false
        )
        context.insert(realGrowth)
        context.insert(realFeeding)
        context.insert(realSleep)
        try context.save()

        let removedCount = try SampleDataSeeder.clearSampleRecords(
            in: context,
            for: profile.id
        )

        XCTAssertEqual(removedCount, 21)

        let growth = try context.fetch(FetchDescriptor<GrowthRecord>())
        let feedings = try context.fetch(FetchDescriptor<FeedingRecord>())
        let sleeps = try context.fetch(FetchDescriptor<SleepRecord>())
        let profiles = try context.fetch(FetchDescriptor<BabyProfile>())

        XCTAssertEqual(growth.count, 1)
        XCTAssertEqual(feedings.count, 1)
        XCTAssertEqual(sleeps.count, 1)
        XCTAssertEqual(growth.first?.id, realGrowth.id)
        XCTAssertEqual(feedings.first?.id, realFeeding.id)
        XCTAssertEqual(sleeps.first?.id, realSleep.id)
        XCTAssertEqual(growth.first?.isSample, false)
        XCTAssertEqual(feedings.first?.isSample, false)
        XCTAssertEqual(sleeps.first?.isSample, false)
        XCTAssertEqual(profiles.count, 1)
        XCTAssertEqual(profiles.first?.id, profile.id)
        XCTAssertTrue(profiles.first?.isSample ?? false)
    }
}

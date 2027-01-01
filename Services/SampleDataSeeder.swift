import Foundation
import SwiftData

/// Inserts a single demo baby and a small set of relative-to-first-launch records
/// only when no baby profile exists. Every seeded row carries `isSample = true`,
/// and seeded rows never use uncertain future timestamps. It also owns the
/// explicit cleanup of sample records so demo data can be separated from the
/// user's own records without deleting the edited baby profile.
enum SampleDataSeeder {
    @discardableResult
    static func seedIfNeeded(
        in context: ModelContext,
        now: Date = .now,
        calendar: Calendar = .current
    ) throws -> Bool {
        var descriptor = FetchDescriptor<BabyProfile>()
        descriptor.fetchLimit = 1
        let existingProfiles = try context.fetch(descriptor)
        guard existingProfiles.isEmpty else { return false }

        let today = calendar.startOfDay(for: now)
        let birthDateLocal = makeBirthDate(today: today, calendar: calendar)
        let birthDate = DateOnly.canonical(fromLocalDate: birthDateLocal, localCalendar: calendar)
        let babyID = UUID()

        let profile = BabyProfile(
            id: babyID,
            name: "小糯米",
            gender: .female,
            birthDate: birthDate,
            birthHeightCM: 50.0,
            birthWeightKG: 3.25,
            isSample: true,
            createdAt: now
        )

        context.insert(profile)

        for record in makeGrowthRecords(babyID: babyID, birthDate: birthDate, now: now, calendar: calendar) {
            context.insert(record)
        }
        for record in makeFeedingRecords(babyID: babyID, now: now, calendar: calendar) {
            context.insert(record)
        }
        for record in makeSleepRecords(babyID: babyID, now: now, calendar: calendar) {
            context.insert(record)
        }

        do {
            try context.save()
            return true
        } catch {
            context.rollback()
            throw error
        }
    }

    // MARK: - Baby

    private static func makeBirthDate(today: Date, calendar: Calendar) -> Date {
        let fiveMonthsAgo = calendar.date(byAdding: .month, value: -5, to: today) ?? today
        return calendar.date(byAdding: .day, value: -12, to: fiveMonthsAgo) ?? fiveMonthsAgo
    }

    // MARK: - Demo cleanup

    /// Deletes only rows marked `isSample` for this baby and leaves user-added
    /// records and the baby profile untouched. Returns the number of deleted
    /// rows. Throws (after rolling back) if the save fails.
    @discardableResult
    static func clearSampleRecords(
        in context: ModelContext,
        for babyID: UUID
    ) throws -> Int {
        let growth = try context.fetch(FetchDescriptor<GrowthRecord>())
            .filter { $0.babyID == babyID && $0.isSample }
        let feeding = try context.fetch(FetchDescriptor<FeedingRecord>())
            .filter { $0.babyID == babyID && $0.isSample }
        let sleep = try context.fetch(FetchDescriptor<SleepRecord>())
            .filter { $0.babyID == babyID && $0.isSample }

        let removedCount = growth.count + feeding.count + sleep.count
        for record in growth { context.delete(record) }
        for record in feeding { context.delete(record) }
        for record in sleep { context.delete(record) }

        do {
            try context.save()
            return removedCount
        } catch {
            context.rollback()
            throw error
        }
    }

    // MARK: - Growth

    private static func makeGrowthRecords(
        babyID: UUID,
        birthDate: Date,
        now: Date,
        calendar: Calendar
    ) -> [GrowthRecord] {
        let birthDateLocal = DateOnly.localDate(fromCanonical: birthDate, localCalendar: calendar)
        let todayCanonical = DateOnly.today(now: now, localCalendar: calendar)
        let samples: [(months: Int, height: Double, weight: Double, head: Double)] = [
            (0, 50.0, 3.25, 34.0),
            (1, 54.5, 4.30, 36.5),
            (2, 58.0, 5.35, 38.3),
            (3, 60.8, 6.15, 39.8),
            (4, 63.2, 6.85, 41.0)
        ]

        return samples.compactMap { sample in
            guard let localDate = calendar.date(
                byAdding: .month,
                value: sample.months,
                to: birthDateLocal
            ) else { return nil }
            let date = DateOnly.canonical(fromLocalDate: localDate, localCalendar: calendar)
            guard date <= todayCanonical else { return nil }

            return GrowthRecord(
                babyID: babyID,
                date: date,
                heightCM: sample.height,
                weightKG: sample.weight,
                headCircumferenceCM: sample.head,
                note: sample.months == 0 ? "出生时的成长记录（模拟）" : "",
                isSample: true
            )
        }
    }

    // MARK: - Feeding

    private static func makeFeedingRecords(
        babyID: UUID,
        now: Date,
        calendar: Calendar
    ) -> [FeedingRecord] {
        var records: [FeedingRecord] = []
        let today = calendar.startOfDay(for: now)
        let elapsed = max(0, now.timeIntervalSince(today))
        let elapsedHours = Int(elapsed / 3600)
        let todayCount = min(3, max(1, 1 + elapsedHours / 4))

        let todaySchedule: [(fraction: Double, type: FeedingType)]
        switch todayCount {
        case 1:
            todaySchedule = [(0.75, .breast)]
        case 2:
            todaySchedule = [(0.45, .formula), (0.80, .breast)]
        default:
            todaySchedule = [(0.25, .formula), (0.55, .breast), (0.85, .solid)]
        }

        for item in todaySchedule {
            let date = today.addingTimeInterval(elapsed * item.fraction)
            records.append(makeFeedingRecord(type: item.type, date: date, babyID: babyID, note: ""))
        }

        let previousDaySchedule: [(hour: Int, minute: Int, type: FeedingType)] = [
            (8, 0, .formula),
            (12, 30, .breast),
            (17, 0, .solid)
        ]

        for dayOffset in 1...3 {
            guard let pastDay = calendar.date(byAdding: .day, value: -dayOffset, to: today) else {
                continue
            }
            for item in previousDaySchedule {
                let minutes = item.hour * 60 + item.minute
                guard let date = calendar.date(byAdding: .minute, value: minutes, to: pastDay), date <= now else {
                    continue
                }
                let note = item.type == .breast ? "示例备注：宝宝今天状态不错" : ""
                records.append(makeFeedingRecord(type: item.type, date: date, babyID: babyID, note: note))
            }
        }

        return records
    }

    private static func makeFeedingRecord(
        type: FeedingType,
        date: Date,
        babyID: UUID,
        note: String
    ) -> FeedingRecord {
        switch type {
        case .breast:
            return FeedingRecord(
                babyID: babyID,
                type: .breast,
                date: date,
                durationMinutes: 15,
                note: note,
                isSample: true
            )
        case .formula:
            return FeedingRecord(
                babyID: babyID,
                type: .formula,
                date: date,
                milkAmountML: 120,
                note: note,
                isSample: true
            )
        case .solid:
            return FeedingRecord(
                babyID: babyID,
                type: .solid,
                date: date,
                solidAmountGrams: 40,
                note: note,
                isSample: true
            )
        }
    }

    // MARK: - Sleep

    private static func makeSleepRecords(
        babyID: UUID,
        now: Date,
        calendar: Calendar
    ) -> [SleepRecord] {
        var records: [SleepRecord] = []
        let today = calendar.startOfDay(for: now)
        guard
            let yesterday = calendar.date(byAdding: .day, value: -1, to: today),
            let dayBeforeYesterday = calendar.date(byAdding: .day, value: -2, to: today)
        else { return records }

        func date(dayStart: Date, hour: Int, minute: Int) -> Date? {
            let minutes = hour * 60 + minute
            return calendar.date(byAdding: .minute, value: minutes, to: dayStart)
        }

        func appendCompleted(start: Date?, end: Date?) {
            guard let start, let end, end > start, start <= now else { return }
            records.append(
                SleepRecord(
                    babyID: babyID,
                    startDate: start,
                    endDate: min(end, now),
                    isSample: true
                )
            )
        }

        // Last night: yesterday 21:30 until today 06:30, or until "now" if the
        // app is first opened before that wake time.
        let lastNightStart = date(dayStart: yesterday, hour: 21, minute: 30)
        let lastNightWake = date(dayStart: today, hour: 6, minute: 30)
        if let lastNightStart, let lastNightWake, lastNightStart <= now {
            appendCompleted(start: lastNightStart, end: min(lastNightWake, now))
        }

        // Today's afternoon nap is seeded only when it is already in the past.
        if let napStart = date(dayStart: today, hour: 13, minute: 0),
           let napEnd = date(dayStart: today, hour: 14, minute: 0),
           napEnd <= now {
            appendCompleted(start: napStart, end: napEnd)
        }

        // Yesterday's nap and the night before last give the history some depth.
        if let yesterdayNapStart = date(dayStart: yesterday, hour: 13, minute: 0),
           let yesterdayNapEnd = date(dayStart: yesterday, hour: 14, minute: 0) {
            appendCompleted(start: yesterdayNapStart, end: yesterdayNapEnd)
        }
        if let priorNightStart = date(dayStart: dayBeforeYesterday, hour: 21, minute: 30),
           let priorNightEnd = date(dayStart: yesterday, hour: 6, minute: 30) {
            appendCompleted(start: priorNightStart, end: priorNightEnd)
        }

        return records
    }
}

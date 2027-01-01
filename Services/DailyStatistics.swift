import Foundation

enum DailyStatistics {
    /// All feeding records whose timestamp falls inside the calendar day of `day`,
    /// newest first. Day boundaries come from the supplied calendar, not a fixed
    /// 24-hour offset.
    static func feedingRecords(
        on day: Date,
        from records: [FeedingRecord],
        calendar: Calendar = .current
    ) -> [FeedingRecord] {
        records
            .filter { calendar.isDate($0.date, inSameDayAs: day) }
            .sorted { lhs, rhs in
                if lhs.date != rhs.date { return lhs.date > rhs.date }
                return lhs.id.uuidString < rhs.id.uuidString
            }
    }

    static func latestFeeding(from records: [FeedingRecord]) -> FeedingRecord? {
        records.max { lhs, rhs in
            if lhs.date != rhs.date { return lhs.date < rhs.date }
            return lhs.id.uuidString < rhs.id.uuidString
        }
    }

    /// Total sleep that overlaps the calendar day of `day`.
    ///
    /// A sleep session spanning midnight is split at midnight: yesterday only
    /// receives the part before midnight and today receives the part after it.
    /// Ongoing sleep is counted up to `now` (and never beyond the day's end).
    static func sleepDuration(
        on day: Date,
        records: [SleepRecord],
        now: Date = .now,
        calendar: Calendar = .current
    ) -> TimeInterval {
        guard let dayInterval = calendar.dateInterval(of: .day, for: day) else { return 0 }
        let upperBound = min(now, dayInterval.end)
        guard upperBound > dayInterval.start else { return 0 }

        return records.reduce(0) { partial, record in
            let sessionEnd = record.endDate ?? now
            let overlapStart = max(record.startDate, dayInterval.start)
            let overlapEnd = min(sessionEnd, upperBound)
            guard overlapEnd > overlapStart else { return partial }
            return partial + overlapEnd.timeIntervalSince(overlapStart)
        }
    }

    /// Sleep sessions that contribute at least one moment to the calendar day.
    static func sleepSessionsTouching(
        day: Date,
        records: [SleepRecord],
        now: Date = .now,
        calendar: Calendar = .current
    ) -> [SleepRecord] {
        guard let dayInterval = calendar.dateInterval(of: .day, for: day) else { return [] }
        let upperBound = min(now, dayInterval.end)
        guard upperBound > dayInterval.start else { return [] }

        return records
            .filter { record in
                let sessionEnd = min(record.endDate ?? now, upperBound)
                let overlapStart = max(record.startDate, dayInterval.start)
                return sessionEnd > overlapStart
            }
            .sorted { $0.startDate > $1.startDate }
    }
}

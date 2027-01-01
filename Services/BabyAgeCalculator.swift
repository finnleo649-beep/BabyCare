import Foundation

struct BabyAge: Equatable {
    let months: Int
    let days: Int

    var formatted: String {
        if months == 0 {
            return "\(days)天"
        }
        if days == 0 {
            return "\(months)个月"
        }
        return "\(months)个月\(days)天"
    }
}

enum BabyAgeCalculator {
    /// Calculates completed calendar months plus remaining days.
    ///
    /// A month is completed on the same day-of-month as the birth date. If that
    /// month is shorter, the last day of that month is the monthiversary
    /// (for example, Jan 31 -> Feb 28/29). Both dates are normalized to the
    /// start of their calendar day, so a birth at 23:00 and a check at 00:01 the
    /// next day count as one calendar day rather than 61 minutes.
    static func age(
        from birthDate: Date,
        to date: Date = .now,
        calendar: Calendar = .current
    ) -> BabyAge? {
        let birth = calendar.startOfDay(for: birthDate)
        let end = calendar.startOfDay(for: date)
        guard birth <= end else { return nil }

        let birthParts = calendar.dateComponents([.year, .month], from: birth)
        let endParts = calendar.dateComponents([.year, .month], from: end)
        guard
            let birthYear = birthParts.year,
            let birthMonth = birthParts.month,
            let endYear = endParts.year,
            let endMonth = endParts.month
        else { return nil }

        var months = max(0, (endYear - birthYear) * 12 + (endMonth - birthMonth))
        while months > 0 {
            guard let anniversary = calendar.date(byAdding: .month, value: months, to: birth) else {
                break
            }
            if anniversary <= end { break }
            months -= 1
        }

        let anchor = calendar.date(byAdding: .month, value: months, to: birth) ?? birth
        guard anchor <= end else { return nil }
        let days = max(0, calendar.dateComponents([.day], from: anchor, to: end).day ?? 0)
        return BabyAge(months: months, days: days)
    }
}

/// Converts calendar-day values between the device's local calendar and a
/// stable storage form.
///
/// `BabyProfile.birthDate` and `GrowthRecord.date` are date-only fields. They
/// are stored at 12:00 UTC on the intended calendar day, so changing the device
/// time zone does not change the stored year/month/day. Use these helpers at
/// every write/read boundary for those two fields. Feeding and sleep timestamps
/// are real instants and must not be passed through this type.
enum DateOnly {
    private static var storageCalendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? TimeZone.current
        return calendar
    }

    /// Date-only fields always use Gregorian year/month/day. The supplied local
    /// calendar contributes its time zone only, so a device set to a non-Gregorian
    /// calendar does not move e.g. Buddhist year 2568 into Gregorian year 2568.
    private static func gregorianCalendar(in timeZone: TimeZone) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        return calendar
    }

    /// Turns a Date picked or created in the local calendar into the canonical
    /// noon-UTC storage value for that same calendar day.
    static func canonical(fromLocalDate date: Date, localCalendar: Calendar = .current) -> Date {
        let parts = gregorianCalendar(in: localCalendar.timeZone)
            .dateComponents([.year, .month, .day], from: date)
        return anchored(year: parts.year, month: parts.month, day: parts.day) ?? date
    }

    /// Turns a canonical date into local noon on the same calendar day, which is
    /// suitable for DatePicker, local age calculation, formatting and Charts.
    static func localDate(fromCanonical date: Date, localCalendar: Calendar = .current) -> Date {
        let parts = storageCalendar.dateComponents([.year, .month, .day], from: date)
        guard let year = parts.year, let month = parts.month, let day = parts.day else {
            return date
        }
        var components = DateComponents()
        components.year = year
        components.month = month
        components.day = day
        components.hour = 12
        return gregorianCalendar(in: localCalendar.timeZone).date(from: components) ?? date
    }

    /// Canonical value for the local calendar day containing `now`.
    static func today(now: Date = .now, localCalendar: Calendar = .current) -> Date {
        let parts = gregorianCalendar(in: localCalendar.timeZone)
            .dateComponents([.year, .month, .day], from: now)
        return anchored(year: parts.year, month: parts.month, day: parts.day) ?? now
    }

    private static func anchored(year: Int?, month: Int?, day: Int?) -> Date? {
        guard let year, let month, let day else { return nil }
        var components = DateComponents()
        components.year = year
        components.month = month
        components.day = day
        components.hour = 12
        return storageCalendar.date(from: components)
    }
}

import Foundation

enum NumberInput {
    static func parseDouble(_ raw: String) -> Double? {
        let normalized = raw
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "，", with: ".")
            .replacingOccurrences(of: ",", with: ".")
        guard !normalized.isEmpty, let value = Double(normalized), value.isFinite else {
            return nil
        }
        return value
    }

    static func parseInteger(_ raw: String) -> Int? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        if let value = Int(trimmed) { return value }
        guard let decimal = parseDouble(trimmed), let value = Int(exactly: decimal) else {
            return nil
        }
        return value
    }
}

enum MeasurementText {
    static func number(_ value: Double, maximumFractionDigits: Int = 2) -> String {
        guard value.isFinite else { return "—" }
        let formatter = NumberFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.numberStyle = .decimal
        formatter.usesGroupingSeparator = false
        formatter.minimumFractionDigits = 0
        formatter.maximumFractionDigits = max(0, maximumFractionDigits)
        return formatter.string(from: NSNumber(value: value)) ?? "\(value)"
    }

    static func cm(_ value: Double) -> String {
        "\(number(value)) cm"
    }

    static func kg(_ value: Double) -> String {
        "\(number(value)) kg"
    }

    static func ml(_ value: Double) -> String {
        "\(number(value)) ml"
    }

    static func grams(_ value: Double) -> String {
        "\(number(value)) g"
    }

    static func minutes(_ value: Int) -> String {
        "\(value) 分钟"
    }
}

enum DurationText {
    static func long(_ interval: TimeInterval) -> String {
        text(interval, hourUnit: "小时", minuteUnit: "分钟")
    }

    static func short(_ interval: TimeInterval) -> String {
        text(interval, hourUnit: "小时", minuteUnit: "分")
    }

    private static func text(_ interval: TimeInterval, hourUnit: String, minuteUnit: String) -> String {
        let safeInterval = max(0, interval.isFinite ? interval : 0)
        if safeInterval > 0 && safeInterval < 60 {
            return "不足1分钟"
        }
        let totalMinutes = Int(safeInterval) / 60
        let hours = totalMinutes / 60
        let minutes = totalMinutes % 60

        if hours > 0 {
            return minutes > 0
                ? "\(hours)\(hourUnit)\(minutes)\(minuteUnit)"
                : "\(hours)\(hourUnit)"
        }
        return "\(minutes)\(minuteUnit)"
    }
}

enum DateText {
    private static func string(from date: Date, format: String, calendar: Calendar) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.calendar = calendar
        formatter.timeZone = calendar.timeZone
        formatter.dateFormat = format
        return formatter.string(from: date)
    }

    static func time(_ date: Date, calendar: Calendar = .current) -> String {
        string(from: date, format: "HH:mm", calendar: calendar)
    }

    static func shortDate(_ date: Date, calendar: Calendar = .current) -> String {
        string(from: date, format: "M月d日", calendar: calendar)
    }

    static func fullDate(_ date: Date, calendar: Calendar = .current) -> String {
        string(from: date, format: "yyyy年M月d日", calendar: calendar)
    }

    static func dateTime(_ date: Date, calendar: Calendar = .current) -> String {
        string(from: date, format: "M月d日 HH:mm", calendar: calendar)
    }

    /// A section heading such as "今天 · 6月15日", "昨天 · 6月14日" or "6月10日".
    static func daySectionTitle(for date: Date, now: Date = .now, calendar: Calendar = .current) -> String {
        if calendar.isDate(date, inSameDayAs: now) {
            return "今天 · \(shortDate(date, calendar: calendar))"
        }
        if let yesterday = calendar.date(byAdding: .day, value: -1, to: now),
           calendar.isDate(date, inSameDayAs: yesterday) {
            return "昨天 · \(shortDate(date, calendar: calendar))"
        }
        if calendar.component(.year, from: date) == calendar.component(.year, from: now) {
            return shortDate(date, calendar: calendar)
        }
        return fullDate(date, calendar: calendar)
    }

    static func recentFeedTime(_ date: Date, now: Date = .now, calendar: Calendar = .current) -> String {
        let clock = time(date, calendar: calendar)
        if calendar.isDate(date, inSameDayAs: now) {
            return "今天 \(clock)"
        }
        if let yesterday = calendar.date(byAdding: .day, value: -1, to: now),
           calendar.isDate(date, inSameDayAs: yesterday) {
            return "昨天 \(clock)"
        }
        if calendar.component(.year, from: date) == calendar.component(.year, from: now) {
            return "\(shortDate(date, calendar: calendar)) \(clock)"
        }
        return "\(fullDate(date, calendar: calendar)) \(clock)"
    }

    static func sleepRange(start: Date, end: Date, calendar: Calendar = .current) -> String {
        let sameDay = calendar.isDate(start, inSameDayAs: end)
        let sameYear = calendar.component(.year, from: start) == calendar.component(.year, from: end)

        if sameDay {
            return "\(shortDate(start, calendar: calendar)) \(time(start, calendar: calendar)) – \(time(end, calendar: calendar))"
        }
        if sameYear {
            return "\(dateTime(start, calendar: calendar)) – \(dateTime(end, calendar: calendar))"
        }
        return "\(fullDate(start, calendar: calendar)) \(time(start, calendar: calendar)) – \(fullDate(end, calendar: calendar)) \(time(end, calendar: calendar))"
    }
}

enum FeedingValueText {
    static func typeName(for record: FeedingRecord) -> String {
        record.type?.displayName ?? "其他喂养"
    }

    static func primaryValue(for record: FeedingRecord) -> String {
        guard let type = record.type else {
            if let minutes = record.durationMinutes { return MeasurementText.minutes(minutes) }
            if let milk = record.milkAmountML { return MeasurementText.ml(milk) }
            if let grams = record.solidAmountGrams { return MeasurementText.grams(grams) }
            return "未填写用量"
        }

        switch type {
        case .breast:
            if let minutes = record.durationMinutes {
                return MeasurementText.minutes(minutes)
            }
            return "未填写时长"
        case .formula:
            if let milk = record.milkAmountML {
                return MeasurementText.ml(milk)
            }
            return "未填写奶量"
        case .solid:
            if let grams = record.solidAmountGrams {
                return MeasurementText.grams(grams)
            }
            return "未填写辅食量"
        }
    }
}

import Foundation

enum ValidationError: LocalizedError, Equatable {
    case emptyName
    case nameTooLong
    case invalidNumber(String)
    case futureBirthDate
    case invalidBirthHeight
    case invalidBirthWeight
    case dateBeforeBirth
    case futureDate
    case noGrowthMeasurements
    case invalidHeight
    case invalidWeight
    case invalidHeadCircumference
    case invalidDuration
    case invalidMilkAmount
    case invalidSolidAmount
    case noteTooLong
    case invalidSleepEnd

    var errorDescription: String? {
        switch self {
        case .emptyName:
            return "请输入宝宝姓名。"
        case .nameTooLong:
            return "宝宝姓名不能超过 20 个字符。"
        case .invalidNumber(let field):
            return "\(field)格式不正确，请输入有效数字。"
        case .futureBirthDate:
            return "出生日期不能晚于今天。"
        case .invalidBirthHeight:
            return "请输入 20–80 cm 之间的出生身高（仅用于核对输入，不是健康标准）。"
        case .invalidBirthWeight:
            return "请输入 0.3–15 kg 之间的出生体重（仅用于核对输入，不是健康标准）。"
        case .dateBeforeBirth:
            return "记录日期不能早于宝宝出生日期。"
        case .futureDate:
            return "记录时间不能晚于当前时间。"
        case .noGrowthMeasurements:
            return "请至少填写身高、体重、头围中的一项。"
        case .invalidHeight:
            return "请输入 20–250 cm 之间的数值（仅用于核对输入，不是健康标准）。"
        case .invalidWeight:
            return "请输入 0.3–150 kg 之间的数值（仅用于核对输入，不是健康标准）。"
        case .invalidHeadCircumference:
            return "请输入 20–80 cm 之间的数值（仅用于核对输入，不是健康标准）。"
        case .invalidDuration:
            return "请输入 1–240 分钟之间的整数喂养时长。"
        case .invalidMilkAmount:
            return "请输入 1–1000 ml 之间的奶量。"
        case .invalidSolidAmount:
            return "请输入 1–1000 g 之间的辅食量。"
        case .noteTooLong:
            return "备注不能超过 200 个字符。"
        case .invalidSleepEnd:
            return "结束时间必须晚于开始时间，请检查设备时间后重试。"
        }
    }
}

/// Input sanity checks only. These generous bounds catch typos and empty forms;
/// they are not growth standards, medical thresholds, or diagnostic criteria.
enum RecordValidator {
    static let maxNameLength = 20
    static let maxNoteLength = 200

    static let birthHeightRange: ClosedRange<Double> = 20...80
    static let birthWeightRange: ClosedRange<Double> = 0.3...15
    static let heightRange: ClosedRange<Double> = 20...250
    static let weightRange: ClosedRange<Double> = 0.3...150
    static let headCircumferenceRange: ClosedRange<Double> = 20...80
    static let durationRange: ClosedRange<Int> = 1...240
    static let milkAmountRange: ClosedRange<Double> = 1...1000
    static let solidAmountRange: ClosedRange<Double> = 1...1000

    private static func trimmed(_ text: String) -> String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func isBeforeBirthDay(_ date: Date, birthDate: Date, calendar: Calendar) -> Bool {
        calendar.startOfDay(for: date) < calendar.startOfDay(for: birthDate)
    }

    static func validateName(_ rawName: String) -> ValidationError? {
        let name = trimmed(rawName)
        if name.isEmpty { return .emptyName }
        if name.count > maxNameLength { return .nameTooLong }
        return nil
    }

    static func validateProfile(
        name: String,
        birthDate: Date,
        birthHeightCM: Double,
        birthWeightKG: Double,
        now: Date = .now,
        calendar: Calendar = .current
    ) -> ValidationError? {
        if let nameError = validateName(name) { return nameError }
        if calendar.startOfDay(for: birthDate) > calendar.startOfDay(for: now) {
            return .futureBirthDate
        }
        guard birthHeightRange.contains(birthHeightCM) else { return .invalidBirthHeight }
        guard birthWeightRange.contains(birthWeightKG) else { return .invalidBirthWeight }
        return nil
    }

    static func validateGrowth(
        date: Date,
        heightCM: Double?,
        weightKG: Double?,
        headCircumferenceCM: Double?,
        note: String,
        birthDate: Date,
        now: Date = .now,
        calendar: Calendar = .current
    ) -> ValidationError? {
        if isBeforeBirthDay(date, birthDate: birthDate, calendar: calendar) {
            return .dateBeforeBirth
        }
        if calendar.startOfDay(for: date) > calendar.startOfDay(for: now) {
            return .futureDate
        }
        if heightCM == nil && weightKG == nil && headCircumferenceCM == nil {
            return .noGrowthMeasurements
        }
        if let heightCM, !heightRange.contains(heightCM) { return .invalidHeight }
        if let weightKG, !weightRange.contains(weightKG) { return .invalidWeight }
        if let headCircumferenceCM, !headCircumferenceRange.contains(headCircumferenceCM) {
            return .invalidHeadCircumference
        }
        if trimmed(note).count > maxNoteLength { return .noteTooLong }
        return nil
    }

    static func validateFeeding(
        type: FeedingType,
        date: Date,
        durationMinutes: Int?,
        milkAmountML: Double?,
        solidAmountGrams: Double?,
        note: String,
        birthDate: Date,
        now: Date = .now,
        calendar: Calendar = .current
    ) -> ValidationError? {
        if date > now { return .futureDate }
        if isBeforeBirthDay(date, birthDate: birthDate, calendar: calendar) {
            return .dateBeforeBirth
        }

        switch type {
        case .breast:
            guard let durationMinutes, durationRange.contains(durationMinutes) else {
                return .invalidDuration
            }
        case .formula:
            guard let milkAmountML, milkAmountRange.contains(milkAmountML) else {
                return .invalidMilkAmount
            }
        case .solid:
            guard let solidAmountGrams, solidAmountRange.contains(solidAmountGrams) else {
                return .invalidSolidAmount
            }
        }

        if trimmed(note).count > maxNoteLength { return .noteTooLong }
        return nil
    }

    static func validateSleepStart(
        at startDate: Date,
        birthDate: Date,
        now: Date = .now,
        calendar: Calendar = .current
    ) -> ValidationError? {
        if startDate > now { return .futureDate }
        if isBeforeBirthDay(startDate, birthDate: birthDate, calendar: calendar) {
            return .dateBeforeBirth
        }
        return nil
    }

    static func validateSleepEnd(startDate: Date, endDate: Date) -> ValidationError? {
        if endDate <= startDate { return .invalidSleepEnd }
        return nil
    }
}

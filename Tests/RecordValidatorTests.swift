import Foundation
import XCTest
@testable import BabyCare

final class RecordValidatorTests: XCTestCase {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Shanghai") ?? TimeZone.current
        return calendar
    }

    private var now: Date {
        makeDate(2025, 6, 15, hour: 12)
    }

    private var birthDate: Date {
        makeDate(2025, 1, 1)
    }

    private func makeDate(
        _ year: Int,
        _ month: Int,
        _ day: Int,
        hour: Int = 9,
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

    // MARK: - Profile

    func testValidProfilePasses() {
        let error = RecordValidator.validateProfile(
            name: "小糯米",
            birthDate: birthDate,
            birthHeightCM: 50,
            birthWeightKG: 3.25,
            now: now,
            calendar: calendar
        )

        XCTAssertNil(error)
    }

    func testProfileNameCannotBeEmptyOrTooLong() {
        XCTAssertEqual(RecordValidator.validateName("   "), .emptyName)
        XCTAssertEqual(
            RecordValidator.validateName(String(repeating: "宝", count: 21)),
            .nameTooLong
        )
        XCTAssertNil(RecordValidator.validateName(String(repeating: "宝", count: 20)))
    }

    func testProfileRejectsFutureBirthDateAndOutOfRangeBirthMeasurements() {
        XCTAssertEqual(
            RecordValidator.validateProfile(
                name: "小糯米",
                birthDate: makeDate(2025, 6, 16),
                birthHeightCM: 50,
                birthWeightKG: 3.25,
                now: now,
                calendar: calendar
            ),
            .futureBirthDate
        )
        XCTAssertEqual(
            RecordValidator.validateProfile(
                name: "小糯米",
                birthDate: birthDate,
                birthHeightCM: 81,
                birthWeightKG: 3.25,
                now: now,
                calendar: calendar
            ),
            .invalidBirthHeight
        )
        XCTAssertEqual(
            RecordValidator.validateProfile(
                name: "小糯米",
                birthDate: birthDate,
                birthHeightCM: 50,
                birthWeightKG: 0.2,
                now: now,
                calendar: calendar
            ),
            .invalidBirthWeight
        )
    }

    // MARK: - Growth

    func testGrowthNeedsAtLeastOneMeasurement() {
        let error = RecordValidator.validateGrowth(
            date: now,
            heightCM: nil,
            weightKG: nil,
            headCircumferenceCM: nil,
            note: "",
            birthDate: birthDate,
            now: now,
            calendar: calendar
        )

        XCTAssertEqual(error, .noGrowthMeasurements)
    }

    func testGrowthRejectsDatesOutsideTheBabyLifetime() {
        let beforeBirth = RecordValidator.validateGrowth(
            date: makeDate(2024, 12, 31),
            heightCM: 55,
            weightKG: nil,
            headCircumferenceCM: nil,
            note: "",
            birthDate: birthDate,
            now: now,
            calendar: calendar
        )
        let tomorrow = RecordValidator.validateGrowth(
            date: makeDate(2025, 6, 16),
            heightCM: 55,
            weightKG: nil,
            headCircumferenceCM: nil,
            note: "",
            birthDate: birthDate,
            now: now,
            calendar: calendar
        )

        XCTAssertEqual(beforeBirth, .dateBeforeBirth)
        XCTAssertEqual(tomorrow, .futureDate)
    }

    func testGrowthRejectsOutOfRangeMeasurements() {
        let baseDate = makeDate(2025, 6, 10)

        XCTAssertEqual(
            RecordValidator.validateGrowth(
                date: baseDate,
                heightCM: 19,
                weightKG: nil,
                headCircumferenceCM: nil,
                note: "",
                birthDate: birthDate,
                now: now,
                calendar: calendar
            ),
            .invalidHeight
        )
        XCTAssertEqual(
            RecordValidator.validateGrowth(
                date: baseDate,
                heightCM: nil,
                weightKG: 151,
                headCircumferenceCM: nil,
                note: "",
                birthDate: birthDate,
                now: now,
                calendar: calendar
            ),
            .invalidWeight
        )
        XCTAssertEqual(
            RecordValidator.validateGrowth(
                date: baseDate,
                heightCM: nil,
                weightKG: nil,
                headCircumferenceCM: 81,
                note: "",
                birthDate: birthDate,
                now: now,
                calendar: calendar
            ),
            .invalidHeadCircumference
        )
        XCTAssertNil(
            RecordValidator.validateGrowth(
                date: baseDate,
                heightCM: 63.2,
                weightKG: 6.8,
                headCircumferenceCM: 41,
                note: "状态不错",
                birthDate: birthDate,
                now: now,
                calendar: calendar
            )
        )
    }

    func testGrowthNoteLengthBoundary() {
        let baseDate = makeDate(2025, 6, 10)
        let noteAtLimit = String(repeating: "a", count: 200)
        let noteOverLimit = String(repeating: "a", count: 201)

        XCTAssertNil(
            RecordValidator.validateGrowth(
                date: baseDate,
                heightCM: 63,
                weightKG: nil,
                headCircumferenceCM: nil,
                note: noteAtLimit,
                birthDate: birthDate,
                now: now,
                calendar: calendar
            )
        )
        XCTAssertEqual(
            RecordValidator.validateGrowth(
                date: baseDate,
                heightCM: 63,
                weightKG: nil,
                headCircumferenceCM: nil,
                note: noteOverLimit,
                birthDate: birthDate,
                now: now,
                calendar: calendar
            ),
            .noteTooLong
        )
    }

    // MARK: - Feeding

    func testFeedingValidatesTheFieldRelevantToEachType() {
        let date = makeDate(2025, 6, 15, hour: 10)

        XCTAssertNil(
            RecordValidator.validateFeeding(
                type: .breast,
                date: date,
                durationMinutes: 15,
                milkAmountML: nil,
                solidAmountGrams: nil,
                note: "",
                birthDate: birthDate,
                now: now,
                calendar: calendar
            )
        )
        XCTAssertEqual(
            RecordValidator.validateFeeding(
                type: .breast,
                date: date,
                durationMinutes: nil,
                milkAmountML: 120,
                solidAmountGrams: nil,
                note: "",
                birthDate: birthDate,
                now: now,
                calendar: calendar
            ),
            .invalidDuration
        )
        XCTAssertNil(
            RecordValidator.validateFeeding(
                type: .formula,
                date: date,
                durationMinutes: nil,
                milkAmountML: 120,
                solidAmountGrams: nil,
                note: "",
                birthDate: birthDate,
                now: now,
                calendar: calendar
            )
        )
        XCTAssertEqual(
            RecordValidator.validateFeeding(
                type: .formula,
                date: date,
                durationMinutes: nil,
                milkAmountML: 0,
                solidAmountGrams: nil,
                note: "",
                birthDate: birthDate,
                now: now,
                calendar: calendar
            ),
            .invalidMilkAmount
        )
        XCTAssertNil(
            RecordValidator.validateFeeding(
                type: .solid,
                date: date,
                durationMinutes: nil,
                milkAmountML: nil,
                solidAmountGrams: 40,
                note: "",
                birthDate: birthDate,
                now: now,
                calendar: calendar
            )
        )
        XCTAssertEqual(
            RecordValidator.validateFeeding(
                type: .solid,
                date: date,
                durationMinutes: nil,
                milkAmountML: nil,
                solidAmountGrams: nil,
                note: "",
                birthDate: birthDate,
                now: now,
                calendar: calendar
            ),
            .invalidSolidAmount
        )
    }

    func testFeedingRejectsFutureAndPreBirthTimesAndLongNotes() {
        let validDate = makeDate(2025, 6, 15, hour: 10)

        XCTAssertEqual(
            RecordValidator.validateFeeding(
                type: .breast,
                date: now.addingTimeInterval(1),
                durationMinutes: 15,
                milkAmountML: nil,
                solidAmountGrams: nil,
                note: "",
                birthDate: birthDate,
                now: now,
                calendar: calendar
            ),
            .futureDate
        )
        XCTAssertEqual(
            RecordValidator.validateFeeding(
                type: .breast,
                date: makeDate(2024, 12, 31),
                durationMinutes: 15,
                milkAmountML: nil,
                solidAmountGrams: nil,
                note: "",
                birthDate: birthDate,
                now: now,
                calendar: calendar
            ),
            .dateBeforeBirth
        )
        XCTAssertEqual(
            RecordValidator.validateFeeding(
                type: .formula,
                date: validDate,
                durationMinutes: nil,
                milkAmountML: 120,
                solidAmountGrams: nil,
                note: String(repeating: "a", count: 201),
                birthDate: birthDate,
                now: now,
                calendar: calendar
            ),
            .noteTooLong
        )
    }

    // MARK: - Sleep

    func testSleepEndMustBeStrictlyAfterStart() {
        let start = makeDate(2025, 6, 15, hour: 9)

        XCTAssertEqual(
            RecordValidator.validateSleepEnd(startDate: start, endDate: start),
            .invalidSleepEnd
        )
        XCTAssertEqual(
            RecordValidator.validateSleepEnd(
                startDate: start,
                endDate: start.addingTimeInterval(-1)
            ),
            .invalidSleepEnd
        )
        XCTAssertNil(
            RecordValidator.validateSleepEnd(
                startDate: start,
                endDate: start.addingTimeInterval(60)
            )
        )
    }

    func testSleepStartRejectsFutureAndPreBirthTimes() {
        XCTAssertEqual(
            RecordValidator.validateSleepStart(
                at: makeDate(2024, 12, 31, hour: 20),
                birthDate: birthDate,
                now: now,
                calendar: calendar
            ),
            .dateBeforeBirth
        )
        XCTAssertEqual(
            RecordValidator.validateSleepStart(
                at: now.addingTimeInterval(60),
                birthDate: birthDate,
                now: now,
                calendar: calendar
            ),
            .futureDate
        )
        XCTAssertNil(
            RecordValidator.validateSleepStart(
                at: now,
                birthDate: birthDate,
                now: now,
                calendar: calendar
            )
        )
    }

    // MARK: - Number parsing

    func testNumberInputAcceptsDotAndCommaDecimalsAndRejectsText() {
        XCTAssertEqual(NumberInput.parseDouble("12.5"), 12.5)
        XCTAssertEqual(NumberInput.parseDouble(" 12,5 "), 12.5)
        XCTAssertEqual(NumberInput.parseDouble("12，5"), 12.5)
        XCTAssertNil(NumberInput.parseDouble(""))
        XCTAssertNil(NumberInput.parseDouble("abc"))
        XCTAssertNil(NumberInput.parseDouble("12.5.1"))
        XCTAssertEqual(NumberInput.parseInteger("15"), 15)
        XCTAssertEqual(NumberInput.parseInteger("15.0"), 15)
        XCTAssertNil(NumberInput.parseInteger("15.5"))
        XCTAssertNil(NumberInput.parseInteger("abc"))
    }
}

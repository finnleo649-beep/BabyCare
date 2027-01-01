import Foundation
import SwiftData

enum FeedingType: String, CaseIterable, Identifiable, Hashable {
    case breast
    case formula
    case solid

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .breast: return "母乳喂养"
        case .formula: return "奶粉喂养"
        case .solid: return "辅食喂养"
        }
    }

    var shortName: String {
        switch self {
        case .breast: return "母乳"
        case .formula: return "奶粉"
        case .solid: return "辅食"
        }
    }
}

@Model
final class FeedingRecord {
    var id: UUID
    var babyID: UUID
    var typeRawValue: String
    var date: Date
    var durationMinutes: Int?
    var milkAmountML: Double?
    var solidAmountGrams: Double?
    var note: String
    var isSample: Bool

    init(
        id: UUID = UUID(),
        babyID: UUID,
        type: FeedingType,
        date: Date,
        durationMinutes: Int? = nil,
        milkAmountML: Double? = nil,
        solidAmountGrams: Double? = nil,
        note: String = "",
        isSample: Bool = false
    ) {
        self.id = id
        self.babyID = babyID
        self.typeRawValue = type.rawValue
        self.date = date
        self.durationMinutes = durationMinutes
        self.milkAmountML = milkAmountML
        self.solidAmountGrams = solidAmountGrams
        self.note = note
        self.isSample = isSample
    }
}

extension FeedingRecord {
    /// Returns `nil` when persisted data contains a type this build does not know.
    var type: FeedingType? {
        FeedingType(rawValue: typeRawValue)
    }
}

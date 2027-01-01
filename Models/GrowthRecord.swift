import Foundation
import SwiftData

@Model
final class GrowthRecord {
    var id: UUID
    var babyID: UUID
    var date: Date
    var heightCM: Double?
    var weightKG: Double?
    var headCircumferenceCM: Double?
    var note: String
    var isSample: Bool

    init(
        id: UUID = UUID(),
        babyID: UUID,
        date: Date,
        heightCM: Double? = nil,
        weightKG: Double? = nil,
        headCircumferenceCM: Double? = nil,
        note: String = "",
        isSample: Bool = false
    ) {
        self.id = id
        self.babyID = babyID
        self.date = date
        self.heightCM = heightCM
        self.weightKG = weightKG
        self.headCircumferenceCM = headCircumferenceCM
        self.note = note
        self.isSample = isSample
    }
}

enum GrowthMetric: String, CaseIterable, Identifiable, Hashable {
    case height
    case weight
    case headCircumference

    var id: String { rawValue }

    var title: String {
        switch self {
        case .height: return "身高"
        case .weight: return "体重"
        case .headCircumference: return "头围"
        }
    }

    var unit: String {
        switch self {
        case .height: return "cm"
        case .weight: return "kg"
        case .headCircumference: return "cm"
        }
    }

    func value(from record: GrowthRecord) -> Double? {
        switch self {
        case .height: return record.heightCM
        case .weight: return record.weightKG
        case .headCircumference: return record.headCircumferenceCM
        }
    }
}

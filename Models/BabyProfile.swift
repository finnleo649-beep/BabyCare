import Foundation
import SwiftData

enum BabyGender: String, CaseIterable, Identifiable, Hashable {
    case female
    case male
    case unspecified

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .female: return "女宝宝"
        case .male: return "男宝宝"
        case .unspecified: return "未设置"
        }
    }

    static let selectableCases: [BabyGender] = [.female, .male, .unspecified]
}

@Model
final class BabyProfile {
    var id: UUID
    var name: String
    var genderRawValue: String
    var birthDate: Date
    var birthHeightCM: Double
    var birthWeightKG: Double
    var isSample: Bool
    var createdAt: Date

    init(
        id: UUID = UUID(),
        name: String,
        gender: BabyGender,
        birthDate: Date,
        birthHeightCM: Double,
        birthWeightKG: Double,
        isSample: Bool = false,
        createdAt: Date = .now
    ) {
        self.id = id
        self.name = name
        self.genderRawValue = gender.rawValue
        self.birthDate = birthDate
        self.birthHeightCM = birthHeightCM
        self.birthWeightKG = birthWeightKG
        self.isSample = isSample
        self.createdAt = createdAt
    }
}

extension BabyProfile {
    /// A computed convenience over the persisted raw value. Unknown stored values
    /// fall back to `unspecified` instead of silently mislabeling the baby.
    var gender: BabyGender {
        get { BabyGender(rawValue: genderRawValue) ?? .unspecified }
        set { genderRawValue = newValue.rawValue }
    }
}

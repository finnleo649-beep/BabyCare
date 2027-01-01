import Foundation

struct GrowthMeasurement: Equatable {
    let value: Double
    let date: Date
}

struct GrowthSummary: Equatable {
    let height: GrowthMeasurement?
    let weight: GrowthMeasurement?
    let headCircumference: GrowthMeasurement?
    let recordCount: Int
    let latestDate: Date?

    var isEmpty: Bool {
        recordCount == 0
    }

    init(records: [GrowthRecord]) {
        let sorted = records.sorted { lhs, rhs in
            if lhs.date != rhs.date { return lhs.date > rhs.date }
            return lhs.id.uuidString < rhs.id.uuidString
        }

        var latestHeight: GrowthMeasurement?
        var latestWeight: GrowthMeasurement?
        var latestHead: GrowthMeasurement?

        for record in sorted {
            if latestHeight == nil, let value = record.heightCM {
                latestHeight = GrowthMeasurement(value: value, date: record.date)
            }
            if latestWeight == nil, let value = record.weightKG {
                latestWeight = GrowthMeasurement(value: value, date: record.date)
            }
            if latestHead == nil, let value = record.headCircumferenceCM {
                latestHead = GrowthMeasurement(value: value, date: record.date)
            }
        }

        height = latestHeight
        weight = latestWeight
        headCircumference = latestHead
        recordCount = records.count
        latestDate = records.map(\.date).max()
    }

    func measurement(for metric: GrowthMetric) -> GrowthMeasurement? {
        switch metric {
        case .height: return height
        case .weight: return weight
        case .headCircumference: return headCircumference
        }
    }
}

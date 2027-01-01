import Foundation
import SwiftData

@Model
final class SleepRecord {
    var id: UUID
    var babyID: UUID
    var startDate: Date
    var endDate: Date?
    var isSample: Bool

    init(
        id: UUID = UUID(),
        babyID: UUID,
        startDate: Date,
        endDate: Date? = nil,
        isSample: Bool = false
    ) {
        self.id = id
        self.babyID = babyID
        self.startDate = startDate
        self.endDate = endDate
        self.isSample = isSample
    }
}

extension SleepRecord {
    var isOngoing: Bool {
        endDate == nil
    }

    /// Elapsed or completed duration. An ongoing sleep is measured up to `now`.
    func duration(at now: Date = .now) -> TimeInterval {
        let effectiveEnd = endDate ?? now
        return max(0, effectiveEnd.timeIntervalSince(startDate))
    }
}

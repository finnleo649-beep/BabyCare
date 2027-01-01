import Foundation
import SwiftData

enum PersistenceController {
    static let schema = Schema([
        BabyProfile.self,
        GrowthRecord.self,
        FeedingRecord.self,
        SleepRecord.self
    ])

    /// The app uses the default on-disk SwiftData store. `inMemory` exists for
    /// tests and for the app's temporary-storage fallback if the disk store
    /// cannot be opened.
    static func makeContainer(inMemory: Bool = false) throws -> ModelContainer {
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: inMemory)
        return try ModelContainer(for: schema, configurations: [configuration])
    }
}

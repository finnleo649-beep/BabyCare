import Foundation
import SwiftData
import XCTest
@testable import BabyCare

final class PersistenceTests: XCTestCase {
    func testInsertDeleteAndSaveAreReflectedInTheStore() throws {
        let container = try PersistenceController.makeContainer(inMemory: true)
        let context = ModelContext(container)
        let now = Date()

        let profile = BabyProfile(
            name: "测试宝宝",
            gender: .male,
            birthDate: DateOnly.canonical(
                fromLocalDate: now.addingTimeInterval(-86_400 * 30)
            ),
            birthHeightCM: 51.5,
            birthWeightKG: 3.4
        )
        context.insert(profile)
        let newRecord = FeedingRecord(
            babyID: profile.id,
            type: .formula,
            date: now,
            milkAmountML: 150
        )
        context.insert(newRecord)
        try context.save()

        var feedings = try context.fetch(FetchDescriptor<FeedingRecord>())
        XCTAssertEqual(feedings.count, 1)
        XCTAssertEqual(feedings.first?.milkAmountML, 150)
        let savedRecord = try XCTUnwrap(feedings.first)
        XCTAssertFalse(savedRecord.isSample)

        context.delete(savedRecord)
        try context.save()

        feedings = try context.fetch(FetchDescriptor<FeedingRecord>())
        XCTAssertTrue(feedings.isEmpty)
        let remainingProfiles = try context.fetch(FetchDescriptor<BabyProfile>())
        XCTAssertEqual(remainingProfiles.count, 1)
    }

    func testSavedRecordsSurviveClosingAndReopeningTheDiskStore() throws {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("BabyCareTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer {
            try? FileManager.default.removeItem(at: directory)
        }

        let storeURL = directory.appendingPathComponent("BabyCare.store")
        let schema = PersistenceController.schema
        let babyID = UUID()
        let birthDate = DateOnly.canonical(
            fromLocalDate: Date(timeIntervalSince1970: 1_700_000_000)
        )

        do {
            let configuration = ModelConfiguration(schema: schema, url: storeURL)
            let container = try ModelContainer(for: schema, configurations: [configuration])
            let context = ModelContext(container)
            let profile = BabyProfile(
                id: babyID,
                name: "持久化测试宝宝",
                gender: .female,
                birthDate: birthDate,
                birthHeightCM: 49.5,
                birthWeightKG: 3.1
            )
            context.insert(profile)
            context.insert(
                GrowthRecord(
                    babyID: babyID,
                    date: birthDate,
                    heightCM: 49.5,
                    weightKG: 3.1
                )
            )
            try context.save()
        }

        let reopenConfiguration = ModelConfiguration(schema: schema, url: storeURL)
        let reopenedContainer = try ModelContainer(
            for: schema,
            configurations: [reopenConfiguration]
        )
        let reopenedContext = ModelContext(reopenedContainer)

        let profiles = try reopenedContext.fetch(FetchDescriptor<BabyProfile>())
        let growthRecords = try reopenedContext.fetch(FetchDescriptor<GrowthRecord>())

        XCTAssertEqual(profiles.count, 1)
        XCTAssertEqual(profiles.first?.id, babyID)
        XCTAssertEqual(profiles.first?.name, "持久化测试宝宝")
        XCTAssertEqual(profiles.first?.birthHeightCM, 49.5)
        XCTAssertEqual(growthRecords.count, 1)
        XCTAssertEqual(growthRecords.first?.babyID, babyID)
        XCTAssertEqual(growthRecords.first?.heightCM, 49.5)
    }
}

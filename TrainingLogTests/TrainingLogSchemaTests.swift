import Foundation
import SwiftData
import XCTest
@testable import TrainingLog

final class TrainingLogSchemaTests: XCTestCase {
    @MainActor
    func testReopenedStoreRestoresDraftAndOrdering() async throws {
        let storeURL = try temporaryStoreURL()
        defer { try? FileManager.default.removeItem(at: storeURL.deletingLastPathComponent()) }
        let draft = exampleDraft()

        try save(draft, at: storeURL)

        let reopened = try TrainingLogPersistence.open(at: storeURL)
        let entries = try reopened.mainContext.fetch(FetchDescriptor<TrainingLogSchemaV1.WorkoutRecord>())
        XCTAssertEqual(entries.map(\.value), [draft])
    }

    @MainActor
    func testDeletingWorkoutCascadesToItsExercisesAndSets() async throws {
        let storeURL = try temporaryStoreURL()
        defer { try? FileManager.default.removeItem(at: storeURL.deletingLastPathComponent()) }
        let workout = exampleDraft()
        let unrelated = Workout(
            id: UUID(),
            startedAt: workout.startedAt,
            rest: workout.rest,
            exercises: [],
            note: "独立记录"
        )
        try save(workout, at: storeURL)
        try save(unrelated, at: storeURL)

        let container = try TrainingLogPersistence.open(at: storeURL)
        let context = container.mainContext
        let workouts = try context.fetch(FetchDescriptor<TrainingLogSchemaV1.WorkoutRecord>())
        let record = try XCTUnwrap(workouts.first { $0.id == workout.id })
        context.delete(record)
        try context.save()

        XCTAssertEqual(try context.fetchCount(FetchDescriptor<TrainingLogSchemaV1.WorkoutExerciseRecord>()), 0)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<TrainingLogSchemaV1.SetRecord>()), 0)
        let remaining = try context.fetch(FetchDescriptor<TrainingLogSchemaV1.WorkoutRecord>())
        XCTAssertEqual(remaining.map(\.value), [unrelated])
    }

    @MainActor
    private func save(_ workout: Workout, at url: URL) throws {
        let container = try TrainingLogPersistence.open(at: url)
        let context = container.mainContext
        context.insert(TrainingLogSchemaV1.WorkoutRecord(workout))
        try context.save()
    }

    private func temporaryStoreURL() throws -> URL {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: false)
        return folder.appendingPathComponent("training.store")
    }

    private func exampleDraft() -> Workout {
        let startedAt = Date(timeIntervalSince1970: 1_700_000_000)
        let warmup = SetEntry(
            id: UUID(), kind: .warmup, weightKg: 20, reps: 8, isCompleted: true,
            completedAt: startedAt.addingTimeInterval(20), targetRestSeconds: 60, actualRestSeconds: 53
        )
        let planned = SetEntry(id: UUID(), kind: .working, isCompleted: false)
        return Workout(
            id: UUID(),
            startedAt: startedAt,
            title: "上肢训练",
            rest: RestSetting(workingSeconds: 90, warmupSeconds: 60),
            exercises: [
                WorkoutExercise(
                    id: UUID(), exerciseID: UUID(),
                    restOverride: RestSetting(workingSeconds: 120, warmupSeconds: 60),
                    sets: [warmup, planned]
                ),
                WorkoutExercise(id: UUID(), exerciseID: UUID(), sets: [])
            ],
            note: "草稿"
        )
    }
}

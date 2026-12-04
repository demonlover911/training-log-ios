import Foundation
import SwiftData

enum TrainingLogSchemaV1: VersionedSchema {
    static var versionIdentifier: Schema.Version { Schema.Version(1, 0, 0) }
    static var models: [any PersistentModel.Type] {
        [WorkoutRecord.self, WorkoutExerciseRecord.self, SetRecord.self]
    }

    @Model
    final class WorkoutRecord {
        @Attribute(.unique) var id: UUID
        var startedAt: Date
        var endedAt: Date?
        var templateID: UUID?
        var title: String?
        var workingRestSeconds: Int
        var warmupRestSeconds: Int
        var note: String
        @Relationship(deleteRule: .cascade, inverse: \WorkoutExerciseRecord.workout)
        var exercises: [WorkoutExerciseRecord]

        init(_ workout: Workout) {
            id = workout.id
            startedAt = workout.startedAt
            endedAt = workout.endedAt
            templateID = workout.templateID
            title = workout.title
            workingRestSeconds = workout.rest.workingSeconds
            warmupRestSeconds = workout.rest.warmupSeconds
            note = workout.note
            exercises = workout.exercises.enumerated().map { WorkoutExerciseRecord($0.element, position: $0.offset) }
        }

        var value: Workout {
            Workout(
                id: id,
                startedAt: startedAt,
                endedAt: endedAt,
                templateID: templateID,
                title: title,
                rest: RestSetting(workingSeconds: workingRestSeconds, warmupSeconds: warmupRestSeconds),
                exercises: exercises.sorted { $0.position < $1.position }.map(\.value),
                note: note
            )
        }
    }

    @Model
    final class WorkoutExerciseRecord {
        @Attribute(.unique) var id: UUID
        var exerciseID: UUID
        var position: Int
        var workingRestSeconds: Int?
        var warmupRestSeconds: Int?
        var workout: WorkoutRecord?
        @Relationship(deleteRule: .cascade, inverse: \SetRecord.exercise)
        var sets: [SetRecord]

        init(_ exercise: WorkoutExercise, position: Int) {
            id = exercise.id
            exerciseID = exercise.exerciseID
            self.position = position
            workingRestSeconds = exercise.restOverride?.workingSeconds
            warmupRestSeconds = exercise.restOverride?.warmupSeconds
            sets = exercise.sets.enumerated().map { SetRecord($0.element, position: $0.offset) }
        }

        var value: WorkoutExercise {
            let restOverride: RestSetting?
            if let workingRestSeconds, let warmupRestSeconds {
                restOverride = RestSetting(workingSeconds: workingRestSeconds, warmupSeconds: warmupRestSeconds)
            } else {
                restOverride = nil
            }
            return WorkoutExercise(
                id: id,
                exerciseID: exerciseID,
                restOverride: restOverride,
                sets: sets.sorted { $0.position < $1.position }.map(\.value)
            )
        }
    }

    @Model
    final class SetRecord {
        @Attribute(.unique) var id: UUID
        var position: Int
        var kind: SetKind
        var weightKg: Double?
        var reps: Int?
        var isCompleted: Bool
        var completedAt: Date?
        var targetRestSeconds: Int?
        var actualRestSeconds: Int?
        var exercise: WorkoutExerciseRecord?

        init(_ set: SetEntry, position: Int) {
            id = set.id
            self.position = position
            kind = set.kind
            weightKg = set.weightKg
            reps = set.reps
            isCompleted = set.isCompleted
            completedAt = set.completedAt
            targetRestSeconds = set.targetRestSeconds
            actualRestSeconds = set.actualRestSeconds
        }

        var value: SetEntry {
            SetEntry(
                id: id,
                kind: kind,
                weightKg: weightKg,
                reps: reps,
                isCompleted: isCompleted,
                completedAt: completedAt,
                targetRestSeconds: targetRestSeconds,
                actualRestSeconds: actualRestSeconds
            )
        }
    }
}

enum TrainingLogMigrationPlan: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] { [TrainingLogSchemaV1.self] }
    static var stages: [MigrationStage] { [] }
}

enum TrainingLogPersistence {
    static func open(at storeURL: URL? = nil) throws -> ModelContainer {
        let schema = Schema(versionedSchema: TrainingLogSchemaV1.self)
        let configuration: ModelConfiguration
        if let storeURL {
            configuration = ModelConfiguration(schema: schema, url: storeURL, cloudKitDatabase: .none)
        } else {
            configuration = ModelConfiguration(schema: schema, cloudKitDatabase: .none)
        }
        return try ModelContainer(for: schema, migrationPlan: TrainingLogMigrationPlan.self, configurations: [configuration])
    }
}

import Foundation

struct WorkoutSummary: Hashable, Codable, Sendable {
    var completedWorkingSets: Int
    var completedWarmupSets: Int
    var volumeKg: Double
    var duration: TimeInterval
    var hasUncountedBodyweight: Bool
}

struct WeeklySummary: Hashable, Codable, Sendable {
    var weekStart: Date
    var workoutCount: Int
    var completedWorkingSets: Int
    var setsByMuscle: [MuscleGroup: Int]
    var volumeKg: Double
    var workoutIDs: [UUID]
}

struct ExerciseSessionRecord: Hashable, Codable, Sendable {
    var workoutID: UUID
    var date: Date
    var sets: [SetEntry]
}

struct ExerciseBest: Hashable, Codable, Sendable {
    var weightKg: Double
    var reps: Int
    var date: Date
    var workoutID: UUID
}

struct DailyNutrition: Hashable, Codable, Sendable {
    var date: Date
    var kcal: Double
    var proteinG: Double
    var carbsG: Double
    var fatG: Double
    var hasMissingValues: Bool
    var hasEstimatedValues: Bool
    var emptySlots: [MealSlot]
}

struct ImportIssue: Hashable, Codable, Sendable {
    var path: String
    var message: String
    var isBlocking: Bool
}

enum ImportPayload: Hashable, Codable, Sendable {
    case plan(WorkoutTemplate)
    case completedWorkout(Workout)
    case meal(Meal)
}

struct ImportDraft: Identifiable, Hashable, Codable, Sendable {
    var id: UUID
    var payloads: [ImportPayload]
    var unmatchedExerciseNames: [String]
    var issues: [ImportIssue]
    var duplicateOf: [UUID]
}

struct RestorePreview: Hashable, Codable, Sendable {
    var workouts: Int
    var meals: Int
    var templates: Int
    var conflicts: Int
    var schemaVersion: Int
}

enum RestoreMode: String, Hashable, Codable, Sendable {
    case merge, replaceAll
}

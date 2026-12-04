import Foundation

enum WeightUnit: String, Codable, CaseIterable, Hashable, Sendable {
    case kg, lb
}

enum SetKind: String, Codable, Hashable, Sendable {
    case warmup, working
}

enum MuscleGroup: String, Codable, CaseIterable, Hashable, Sendable {
    case chest, back, shoulders, biceps, triceps, quads, hamstrings, glutes, calves, core, fullBody
}

enum Equipment: String, Codable, CaseIterable, Hashable, Sendable {
    case barbell, dumbbell, machine, cable, bodyweight, kettlebell, band, other
}

struct Exercise: Identifiable, Hashable, Codable, Sendable {
    var id: UUID
    var name: String
    var aliases: [String]
    var muscleGroups: [MuscleGroup]
    var equipment: Equipment
    var isBodyweight: Bool
    var isCustom: Bool
    var isArchived: Bool
}

struct RestSetting: Hashable, Codable, Sendable {
    var workingSeconds: Int
    var warmupSeconds: Int
}

struct SetEntry: Identifiable, Hashable, Codable, Sendable {
    var id: UUID
    var kind: SetKind
    var weightKg: Double?
    var reps: Int?
    var isCompleted: Bool
    var completedAt: Date?
    var targetRestSeconds: Int?
    var actualRestSeconds: Int?
}

struct WorkoutExercise: Identifiable, Hashable, Codable, Sendable {
    var id: UUID
    var exerciseID: UUID
    var restOverride: RestSetting?
    var sets: [SetEntry]
}

struct Workout: Identifiable, Hashable, Codable, Sendable {
    var id: UUID
    var startedAt: Date
    var endedAt: Date?
    var templateID: UUID?
    var title: String?
    var rest: RestSetting
    var exercises: [WorkoutExercise]
    var note: String
}

struct WorkoutTemplate: Identifiable, Hashable, Codable, Sendable {
    var id: UUID
    var name: String
    var rest: RestSetting
    var exercises: [WorkoutExercise]
}

struct ScheduledWorkout: Identifiable, Hashable, Codable, Sendable {
    var id: UUID
    var date: Date
    var templateID: UUID
}

struct RestTimerState: Hashable, Codable, Sendable {
    var startedAt: Date
    var endsAt: Date
    var targetSeconds: Int
    var setID: UUID
}

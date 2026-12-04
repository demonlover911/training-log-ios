import Foundation

@MainActor
protocol ExerciseLibrary {
    func search(_ text: String, muscle: MuscleGroup?, equipment: Equipment?) -> [Exercise]
    func exercise(_ id: UUID) -> Exercise?
    func create(_ exercise: Exercise) throws -> Exercise
    func update(_ exercise: Exercise) throws
    func archive(_ id: UUID) throws
}

@MainActor
protocol WorkoutStore {
    var activeWorkout: Workout? { get }
    func startWorkout(from templateID: UUID?) throws -> Workout
    func save(_ workout: Workout) throws
    func finish(_ workoutID: UUID, endedAt: Date) throws
    func discardActive() throws
    func workouts(in range: DateInterval) -> [Workout]
    func workout(_ id: UUID) -> Workout?
    func delete(_ id: UUID) throws
    func lastSession(of exerciseID: UUID, before date: Date) -> ExerciseSessionRecord?
    func summary(of workout: Workout) -> WorkoutSummary
}

@MainActor
protocol TemplateStore {
    func templates() -> [WorkoutTemplate]
    func save(_ template: WorkoutTemplate) throws
    func delete(_ id: UUID) throws
    func makeTemplate(from workoutID: UUID, name: String) throws -> WorkoutTemplate
    func schedule(_ templateID: UUID, on date: Date) throws
    func scheduled(in range: DateInterval) -> [ScheduledWorkout]
    func unschedule(_ id: UUID) throws
}

@MainActor
protocol StatsService {
    func weeklySummary(containing date: Date) -> WeeklySummary
    func history(of exerciseID: UUID, limit: Int) -> [ExerciseSessionRecord]
    func best(of exerciseID: UUID) -> ExerciseBest?
}

@MainActor
protocol RestTimerEngine {
    var state: RestTimerState? { get }
    func start(for setID: UUID, targetSeconds: Int) throws
    func adjust(by seconds: Int) throws
    func end() throws
    func restoreIfNeeded()
}

@MainActor
protocol NutritionStore {
    func meals(on date: Date) -> [Meal]
    func save(_ meal: Meal) throws
    func delete(_ id: UUID) throws
    func recentMeals(limit: Int) -> [Meal]
    func frequentMeals(limit: Int) -> [Meal]
    func daily(on date: Date) -> DailyNutrition
}

@MainActor
protocol BodyWeightStore {
    func entries(in range: DateInterval) -> [BodyWeightEntry]
    func latest(onOrBefore date: Date) -> BodyWeightEntry?
    func save(_ entry: BodyWeightEntry) throws
    func delete(_ id: UUID) throws
}

@MainActor
protocol PreferencesStore {
    var preferences: UserPreferences { get }
    func update(_ preferences: UserPreferences) throws
}

@MainActor
protocol ImportService {
    func parse(_ data: Data) -> ImportDraft
    func commit(_ draft: ImportDraft) throws
}

@MainActor
protocol BackupService {
    func exportAll() throws -> URL
    func previewRestore(_ data: Data) throws -> RestorePreview
    func restore(_ data: Data, mode: RestoreMode) throws
}

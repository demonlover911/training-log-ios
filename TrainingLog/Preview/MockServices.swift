// 各服务协议的内存实现，共享同一个 MockDatabase。

import Foundation

@MainActor
final class MockExerciseLibrary: ExerciseLibrary {
    private let db: MockDatabase
    init(db: MockDatabase) { self.db = db }

    func search(_ text: String, muscle: MuscleGroup?, equipment: Equipment?) -> [Exercise] {
        let query = Self.normalize(text)
        return db.exercises.filter { exercise in
            guard !exercise.isArchived else { return false }
            if let muscle, !exercise.muscleGroups.contains(muscle) { return false }
            if let equipment, exercise.equipment != equipment { return false }
            guard !query.isEmpty else { return true }
            return ([exercise.name] + exercise.aliases).contains { Self.normalize($0).contains(query) }
        }
    }

    func exercise(_ id: UUID) -> Exercise? { db.exercise(id) }

    func create(_ exercise: Exercise) throws -> Exercise {
        var created = exercise
        created.isCustom = true
        db.exercises.append(created)
        return created
    }

    func update(_ exercise: Exercise) throws {
        guard let index = db.exercises.firstIndex(where: { $0.id == exercise.id }) else { throw MockError.notFound }
        db.exercises[index] = exercise
    }

    func archive(_ id: UUID) throws {
        guard let index = db.exercises.firstIndex(where: { $0.id == id }) else { throw MockError.notFound }
        db.exercises[index].isArchived = true
    }

    private static func normalize(_ text: String) -> String {
        text.applyingTransform(.fullwidthToHalfwidth, reverse: false)?
            .lowercased()
            .replacingOccurrences(of: " ", with: "") ?? text.lowercased()
    }
}

@MainActor
final class MockWorkoutStore: WorkoutStore {
    private let db: MockDatabase
    init(db: MockDatabase) { self.db = db }

    var activeWorkout: Workout? { db.workouts.first(where: \.isInProgress) }

    func startWorkout(from templateID: UUID?) throws -> Workout {
        guard activeWorkout == nil else { throw MockError.alreadyInProgress }
        var workout = Workout.make(startedAt: .now, templateID: templateID, rest: db.preferences.defaultRest)
        if let templateID, let template = db.templates.first(where: { $0.id == templateID }) {
            workout.title = template.name
            workout.rest = template.rest
            workout.exercises = template.exercises.map { $0.copiedWithNewIDs(resetCompletion: false) }
        }
        db.workouts.insert(workout, at: 0)
        return workout
    }

    func save(_ workout: Workout) throws {
        if let index = db.workouts.firstIndex(where: { $0.id == workout.id }) {
            db.workouts[index] = workout
        } else {
            db.workouts.insert(workout, at: 0)
        }
    }

    func finish(_ workoutID: UUID, endedAt: Date) throws {
        guard let index = db.workouts.firstIndex(where: { $0.id == workoutID }) else { throw MockError.notFound }
        db.workouts[index].endedAt = endedAt
        db.restTimer = nil
    }

    func discardActive() throws {
        db.workouts.removeAll(where: \.isInProgress)
        db.restTimer = nil
    }

    func workouts(in range: DateInterval) -> [Workout] {
        db.workouts
            .filter { range.containsHalfOpen($0.startedAt) }
            .sorted { $0.startedAt > $1.startedAt }
    }

    func workout(_ id: UUID) -> Workout? { db.workouts.first { $0.id == id } }

    func delete(_ id: UUID) throws {
        db.workouts.removeAll { $0.id == id }
    }

    func lastSession(of exerciseID: UUID, before date: Date) -> ExerciseSessionRecord? {
        db.workouts
            .filter { !$0.isInProgress && $0.startedAt < date }
            .sorted { $0.startedAt > $1.startedAt }
            .lazy
            .compactMap { workout -> ExerciseSessionRecord? in
                guard let item = workout.exercises.first(where: { $0.exerciseID == exerciseID }) else { return nil }
                return ExerciseSessionRecord(workoutID: workout.id, date: workout.startedAt, sets: item.sets)
            }
            .first
    }

    func summary(of workout: Workout) -> WorkoutSummary { db.summary(of: workout) }
}

@MainActor
final class MockTemplateStore: TemplateStore {
    private let db: MockDatabase
    init(db: MockDatabase) { self.db = db }

    func templates() -> [WorkoutTemplate] { db.templates }

    func save(_ template: WorkoutTemplate) throws {
        if let index = db.templates.firstIndex(where: { $0.id == template.id }) {
            db.templates[index] = template
        } else {
            db.templates.append(template)
        }
    }

    func delete(_ id: UUID) throws {
        db.templates.removeAll { $0.id == id }
        db.scheduled.removeAll { $0.templateID == id }
    }

    func makeTemplate(from workoutID: UUID, name: String) throws -> WorkoutTemplate {
        guard let workout = db.workouts.first(where: { $0.id == workoutID }) else { throw MockError.notFound }
        let exercises = workout.exercises.map { $0.copiedWithNewIDs(resetCompletion: true) }
        let template = WorkoutTemplate.make(name: name, rest: workout.rest, exercises: exercises)
        db.templates.append(template)
        return template
    }

    func schedule(_ templateID: UUID, on date: Date) throws {
        db.scheduled.append(ScheduledWorkout(id: UUID(), date: db.calendar.startOfDay(for: date), templateID: templateID))
    }

    func scheduled(in range: DateInterval) -> [ScheduledWorkout] {
        db.scheduled.filter { range.containsHalfOpen($0.date) }.sorted { $0.date < $1.date }
    }

    func unschedule(_ id: UUID) throws {
        db.scheduled.removeAll { $0.id == id }
    }
}

@MainActor
final class MockStatsService: StatsService {
    private let db: MockDatabase
    init(db: MockDatabase) { self.db = db }

    func weeklySummary(containing date: Date) -> WeeklySummary {
        let week = db.calendar.dateInterval(of: .weekOfYear, for: date)
            ?? DateInterval(start: db.calendar.startOfDay(for: date), duration: 7 * 86_400)
        let workouts = db.workouts.filter { !$0.isInProgress && week.containsHalfOpen($0.startedAt) }
        var setsByMuscle: [MuscleGroup: Int] = [:]
        for workout in workouts {
            for item in workout.exercises {
                guard let muscle = db.exercise(item.exerciseID)?.primaryMuscle else { continue }
                let count = item.sets.filter { $0.isCompleted && $0.kind == .working }.count
                if count > 0 { setsByMuscle[muscle, default: 0] += count }
            }
        }
        let summaries = workouts.map { db.summary(of: $0) }
        return WeeklySummary(
            weekStart: week.start,
            workoutCount: workouts.count,
            completedWorkingSets: summaries.map(\.completedWorkingSets).reduce(0, +),
            setsByMuscle: setsByMuscle,
            volumeKg: summaries.map(\.volumeKg).reduce(0, +),
            workoutIDs: workouts.map(\.id)
        )
    }

    func history(of exerciseID: UUID, limit: Int) -> [ExerciseSessionRecord] {
        Array(
            db.workouts
                .filter { !$0.isInProgress }
                .sorted { $0.startedAt > $1.startedAt }
                .compactMap { workout -> ExerciseSessionRecord? in
                    guard let item = workout.exercises.first(where: { $0.exerciseID == exerciseID }) else { return nil }
                    return ExerciseSessionRecord(workoutID: workout.id, date: workout.startedAt, sets: item.sets)
                }
                .prefix(limit)
        )
    }

    func best(of exerciseID: UUID) -> ExerciseBest? {
        var best: ExerciseBest?
        for workout in db.workouts where !workout.isInProgress {
            for item in workout.exercises where item.exerciseID == exerciseID {
                for set in item.sets where set.isCompleted && set.kind == .working {
                    guard let kg = set.weightKg, let reps = set.reps else { continue }
                    if best == nil || kg > best!.weightKg || (kg == best!.weightKg && reps > best!.reps) {
                        best = ExerciseBest(weightKg: kg, reps: reps, date: workout.startedAt, workoutID: workout.id)
                    }
                }
            }
        }
        return best
    }
}

@MainActor
final class MockRestTimerEngine: RestTimerEngine {
    private let db: MockDatabase
    init(db: MockDatabase) { self.db = db }

    var state: RestTimerState? { db.restTimer }

    func start(for setID: UUID, targetSeconds: Int) throws {
        if db.restTimer != nil { try end() }
        let now = Date.now
        db.restTimer = RestTimerState(
            startedAt: now,
            endsAt: now.addingTimeInterval(TimeInterval(targetSeconds)),
            targetSeconds: targetSeconds,
            setID: setID
        )
    }

    func adjust(by seconds: Int) throws {
        guard var timer = db.restTimer else { return }
        let newTarget = max(0, timer.targetSeconds + seconds)
        timer.targetSeconds = newTarget
        timer.endsAt = timer.startedAt.addingTimeInterval(TimeInterval(newTarget))
        db.restTimer = timer
    }

    func end() throws {
        guard let timer = db.restTimer else { return }
        db.restTimer = nil
        let actual = Int(Date.now.timeIntervalSince(timer.startedAt).rounded())
        guard let workoutIndex = db.workouts.firstIndex(where: \.isInProgress) else { return }
        for exerciseIndex in db.workouts[workoutIndex].exercises.indices {
            if let setIndex = db.workouts[workoutIndex].exercises[exerciseIndex].sets.firstIndex(where: { $0.id == timer.setID }) {
                db.workouts[workoutIndex].exercises[exerciseIndex].sets[setIndex].actualRestSeconds = actual
                return
            }
        }
    }

    func restoreIfNeeded() {}
}

@MainActor
final class MockNutritionStore: NutritionStore {
    private let db: MockDatabase
    init(db: MockDatabase) { self.db = db }

    func meals(on date: Date) -> [Meal] {
        db.meals
            .filter { db.calendar.isDate($0.date, inSameDayAs: date) }
            .sorted { MealSlot.allCases.firstIndex(of: $0.slot)! < MealSlot.allCases.firstIndex(of: $1.slot)! }
    }

    func save(_ meal: Meal) throws {
        if let index = db.meals.firstIndex(where: { $0.id == meal.id }) {
            db.meals[index] = meal
        } else {
            db.meals.append(meal)
        }
    }

    func delete(_ id: UUID) throws {
        db.meals.removeAll { $0.id == id }
    }

    func recentMeals(limit: Int) -> [Meal] {
        Array(db.meals.sorted { $0.date > $1.date }.prefix(limit))
    }

    func frequentMeals(limit: Int) -> [Meal] {
        let groups = Dictionary(grouping: db.meals) { $0.items.map(\.name).sorted().joined(separator: "|") }
        return Array(
            groups.values
                .sorted { $0.count > $1.count }
                .compactMap { $0.max { $0.date < $1.date } }
                .prefix(limit)
        )
    }

    func daily(on date: Date) -> DailyNutrition { db.daily(on: date) }
}

@MainActor
final class MockBodyWeightStore: BodyWeightStore {
    private let db: MockDatabase
    init(db: MockDatabase) { self.db = db }

    func entries(in range: DateInterval) -> [BodyWeightEntry] {
        db.bodyWeights.filter { range.containsHalfOpen($0.date) }.sorted { $0.date > $1.date }
    }

    func latest(onOrBefore date: Date) -> BodyWeightEntry? { db.latestBodyWeight(onOrBefore: date) }

    func save(_ entry: BodyWeightEntry) throws {
        if let index = db.bodyWeights.firstIndex(where: { $0.id == entry.id }) {
            db.bodyWeights[index] = entry
        } else {
            db.bodyWeights.append(entry)
        }
    }

    func delete(_ id: UUID) throws {
        db.bodyWeights.removeAll { $0.id == id }
    }
}

@MainActor
final class MockPreferencesStore: PreferencesStore {
    private let db: MockDatabase
    init(db: MockDatabase) { self.db = db }

    var preferences: UserPreferences { db.preferences }

    func update(_ preferences: UserPreferences) throws {
        db.preferences = preferences
    }
}

/// 只校验是不是 JSON，不解析内容；真正的解析由后端实现。
@MainActor
final class MockImportService: ImportService {
    func parse(_ data: Data) -> ImportDraft {
        guard (try? JSONSerialization.jsonObject(with: data)) != nil else {
            return ImportDraft(
                id: UUID(),
                payloads: [],
                unmatchedExerciseNames: [],
                issues: [ImportIssue(path: "$", message: "不是有效的 JSON", isBlocking: true)],
                duplicateOf: []
            )
        }
        return ImportDraft(
            id: UUID(),
            payloads: [],
            unmatchedExerciseNames: [],
            issues: [ImportIssue(path: "$", message: "Mock 版本不解析导入内容", isBlocking: false)],
            duplicateOf: []
        )
    }

    func commit(_ draft: ImportDraft) throws {
        guard draft.canCommit else { throw MockError.blockingIssues }
    }
}

@MainActor
final class MockBackupService: BackupService {
    private struct Snapshot: Codable {
        var schemaVersion = 1
        var exportedAt = Date.now
        var exercises: [Exercise]
        var workouts: [Workout]
        var templates: [WorkoutTemplate]
        var scheduled: [ScheduledWorkout]
        var meals: [Meal]
        var bodyWeights: [BodyWeightEntry]
        var preferences: UserPreferences
    }

    private let db: MockDatabase
    init(db: MockDatabase) { self.db = db }

    private var encoder: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return encoder
    }

    private func decode(_ data: Data) throws -> Snapshot {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        do { return try decoder.decode(Snapshot.self, from: data) } catch { throw MockError.unsupportedBackup }
    }

    func exportAll() throws -> URL {
        let snapshot = Snapshot(
            exercises: db.exercises.filter(\.isCustom),
            workouts: db.workouts.filter { !$0.isInProgress },
            templates: db.templates,
            scheduled: db.scheduled,
            meals: db.meals,
            bodyWeights: db.bodyWeights,
            preferences: db.preferences
        )
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("训练记录备份.json")
        try encoder.encode(snapshot).write(to: url, options: .atomic)
        return url
    }

    func previewRestore(_ data: Data) throws -> RestorePreview {
        let snapshot = try decode(data)
        let existing = Set(db.workouts.map(\.id))
        return RestorePreview(
            workouts: snapshot.workouts.count,
            meals: snapshot.meals.count,
            templates: snapshot.templates.count,
            conflicts: snapshot.workouts.filter { existing.contains($0.id) }.count,
            schemaVersion: snapshot.schemaVersion
        )
    }

    func restore(_ data: Data, mode: RestoreMode) throws {
        let snapshot = try decode(data)
        switch mode {
        case .replaceAll:
            db.exercises = db.exercises.filter { !$0.isCustom } + snapshot.exercises
            db.workouts = snapshot.workouts
            db.templates = snapshot.templates
            db.scheduled = snapshot.scheduled
            db.meals = snapshot.meals
            db.bodyWeights = snapshot.bodyWeights
            db.preferences = snapshot.preferences
        case .merge:
            db.exercises += snapshot.exercises.filter { new in !db.exercises.contains { $0.id == new.id } }
            db.workouts += snapshot.workouts.filter { new in !db.workouts.contains { $0.id == new.id } }
            db.templates += snapshot.templates.filter { new in !db.templates.contains { $0.id == new.id } }
            db.scheduled += snapshot.scheduled.filter { new in !db.scheduled.contains { $0.id == new.id } }
            db.meals += snapshot.meals.filter { new in !db.meals.contains { $0.id == new.id } }
            db.bodyWeights += snapshot.bodyWeights.filter { new in !db.bodyWeights.contains { $0.id == new.id } }
        }
    }
}

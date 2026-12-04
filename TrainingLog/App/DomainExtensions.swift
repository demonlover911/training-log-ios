// 前端侧对 Domain 类型的便捷扩展：只读计算属性和带默认值的构造方法，不改变 Domain 本身。
// 后端如果也需要，可以把它们移进 Domain/。

import Foundation

extension Workout {
    var isInProgress: Bool { endedAt == nil }

    /// 界面显示用：有标题用标题，否则用「训练」。
    var displayTitle: String {
        guard let title, !title.trimmingCharacters(in: .whitespaces).isEmpty else { return "训练" }
        return title
    }

    static func make(
        startedAt: Date,
        endedAt: Date? = nil,
        templateID: UUID? = nil,
        title: String? = nil,
        rest: RestSetting,
        exercises: [WorkoutExercise] = [],
        note: String = ""
    ) -> Workout {
        Workout(id: UUID(), startedAt: startedAt, endedAt: endedAt, templateID: templateID,
                title: title, rest: rest, exercises: exercises, note: note)
    }
}

extension WorkoutExercise {
    static func make(exerciseID: UUID, restOverride: RestSetting? = nil, sets: [SetEntry] = []) -> WorkoutExercise {
        WorkoutExercise(id: UUID(), exerciseID: exerciseID, restOverride: restOverride, sets: sets)
    }

    /// 复制一份并换上新的 ID，用于从模板开练或从训练生成模板。
    func copiedWithNewIDs(resetCompletion: Bool) -> WorkoutExercise {
        var copy = self
        copy.id = UUID()
        copy.sets = sets.map { set in
            if resetCompletion {
                return .planned(kind: set.kind, weightKg: set.weightKg, reps: set.reps)
            }
            var newSet = set
            newSet.id = UUID()
            return newSet
        }
        return copy
    }
}

extension SetEntry {
    /// 未完成的组，模板目标值或新增的一组。
    static func planned(kind: SetKind = .working, weightKg: Double? = nil, reps: Int? = nil) -> SetEntry {
        SetEntry(id: UUID(), kind: kind, weightKg: weightKg, reps: reps, isCompleted: false)
    }
}

extension WorkoutTemplate {
    static func make(name: String, rest: RestSetting, exercises: [WorkoutExercise] = []) -> WorkoutTemplate {
        WorkoutTemplate(id: UUID(), name: name, rest: rest, exercises: exercises)
    }
}

extension RestSetting {
    static let standard = RestSetting(workingSeconds: 120, warmupSeconds: 60)

    func seconds(for kind: SetKind) -> Int {
        kind == .warmup ? warmupSeconds : workingSeconds
    }
}

extension Exercise {
    var primaryMuscle: MuscleGroup? { muscleGroups.first }
}

extension FoodItem {
    static func make(
        name: String,
        amount: Double? = nil,
        amountUnit: String? = nil,
        kcal: Double? = nil,
        proteinG: Double? = nil,
        carbsG: Double? = nil,
        fatG: Double? = nil,
        isEstimated: Bool = false
    ) -> FoodItem {
        FoodItem(id: UUID(), name: name, amount: amount, amountUnit: amountUnit, kcal: kcal,
                 proteinG: proteinG, carbsG: carbsG, fatG: fatG, isEstimated: isEstimated)
    }
}

extension UserPreferences {
    static let defaults = UserPreferences(displayUnit: .kg, defaultRest: .standard, weekStartsOnMonday: true)
}

extension RestTimerState {
    func remaining(at now: Date) -> TimeInterval { endsAt.timeIntervalSince(now) }
}

extension ImportDraft {
    var canCommit: Bool { !issues.contains(where: \.isBlocking) }
}

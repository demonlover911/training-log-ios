// 前端开发用的内存数据，后端真实实现完成前替代 SwiftData。
// 统计逻辑按 docs/开发规划.md 第 5.2 节的口径简单实现，仅供界面开发，以后端实现为准。

import Foundation
import Observation

enum MockError: LocalizedError {
    case notFound
    case alreadyInProgress
    case blockingIssues
    case unsupportedBackup

    var errorDescription: String? {
        switch self {
        case .notFound: "找不到这条记录"
        case .alreadyInProgress: "已有进行中的训练"
        case .blockingIssues: "导入内容有需要先修正的问题"
        case .unsupportedBackup: "无法识别这个备份文件"
        }
    }
}

extension DateInterval {
    /// 含起点、不含终点。Foundation 的 contains 两端都含，恰在下一周零点的记录会同时落进两周。
    func containsHalfOpen(_ date: Date) -> Bool {
        date >= start && date < end
    }
}

@MainActor
@Observable
final class MockDatabase {
    var exercises: [Exercise] = []
    var workouts: [Workout] = []
    var templates: [WorkoutTemplate] = []
    var scheduled: [ScheduledWorkout] = []
    var meals: [Meal] = []
    var bodyWeights: [BodyWeightEntry] = []
    var preferences = UserPreferences.defaults
    var restTimer: RestTimerState?

    var calendar: Calendar {
        var calendar = Calendar.current
        calendar.firstWeekday = preferences.weekStartsOnMonday ? 2 : 1
        return calendar
    }

    func exercise(_ id: UUID) -> Exercise? {
        exercises.first { $0.id == id }
    }

    func latestBodyWeight(onOrBefore date: Date) -> BodyWeightEntry? {
        bodyWeights.filter { $0.date <= date }.max { $0.date < $1.date }
    }

    // MARK: 统计口径（简化版）

    func summary(of workout: Workout, now: Date = .now) -> WorkoutSummary {
        var working = 0
        var warmup = 0
        var volume = 0.0
        var uncounted = false
        for item in workout.exercises {
            let isBodyweight = exercise(item.exerciseID)?.isBodyweight ?? false
            for set in item.sets where set.isCompleted {
                guard set.kind == .working else { warmup += 1; continue }
                working += 1
                guard let reps = set.reps else { continue }
                if isBodyweight {
                    if let body = latestBodyWeight(onOrBefore: workout.startedAt) {
                        volume += (body.weightKg + (set.weightKg ?? 0)) * Double(reps)
                    } else {
                        uncounted = true
                    }
                } else if let kg = set.weightKg {
                    volume += kg * Double(reps)
                }
            }
        }
        return WorkoutSummary(
            completedWorkingSets: working,
            completedWarmupSets: warmup,
            volumeKg: volume,
            duration: (workout.endedAt ?? now).timeIntervalSince(workout.startedAt),
            hasUncountedBodyweight: uncounted
        )
    }

    func daily(on date: Date) -> DailyNutrition {
        let dayMeals = meals.filter { calendar.isDate($0.date, inSameDayAs: date) }
        let items = dayMeals.flatMap(\.items)
        let hasMissing = items.contains { $0.kcal == nil || $0.proteinG == nil || $0.carbsG == nil || $0.fatG == nil }
        let filledSlots = Set(dayMeals.filter { !$0.items.isEmpty }.map(\.slot))
        return DailyNutrition(
            date: calendar.startOfDay(for: date),
            kcal: items.compactMap(\.kcal).reduce(0, +),
            proteinG: items.compactMap(\.proteinG).reduce(0, +),
            carbsG: items.compactMap(\.carbsG).reduce(0, +),
            fatG: items.compactMap(\.fatG).reduce(0, +),
            hasMissingValues: hasMissing,
            hasEstimatedValues: items.contains(where: \.isEstimated),
            emptySlots: MealSlot.allCases.filter { !filledSlots.contains($0) }
        )
    }
}

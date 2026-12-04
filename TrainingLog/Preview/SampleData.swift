// 预览和 Mock 运行用的样例数据。动作库直接读取后端的 Resources/exercises.json，ID 与正式数据一致。

import Foundation

extension MockDatabase {
    enum Seed {
        /// 只有内置动作库，用于预览首次启动和空状态。
        case empty
        /// 另有几次历史训练、模板、今日饮食和体重。
        case sample
    }

    static func make(_ seed: Seed = .sample, now: Date = .now) -> MockDatabase {
        let db = MockDatabase()
        db.exercises = builtInExercises
        guard seed == .sample else { return db }

        let byName = Dictionary(uniqueKeysWithValues: db.exercises.map { ($0.name, $0.id) })
        func id(_ name: String) -> UUID {
            guard let id = byName[name] else { preconditionFailure("exercises.json 中没有「\(name)」") }
            return id
        }
        let calendar = db.calendar
        func day(_ offset: Int, hour: Int = 19) -> Date {
            let base = calendar.date(byAdding: .day, value: offset, to: calendar.startOfDay(for: now))!
            return calendar.date(byAdding: .hour, value: hour, to: base)!
        }
        func done(_ kg: Double?, _ reps: Int, warmup: Bool = false, at date: Date) -> SetEntry {
            SetEntry(id: UUID(), kind: warmup ? .warmup : .working, weightKg: kg, reps: reps, isCompleted: true,
                     completedAt: date, targetRestSeconds: warmup ? 60 : 120, actualRestSeconds: warmup ? 65 : 128)
        }
        func target(_ kg: Double?, _ reps: Int) -> SetEntry { .planned(weightKg: kg, reps: reps) }

        let push = WorkoutTemplate.make(name: "推", rest: .standard, exercises: [
            .make(exerciseID: id("杠铃卧推"), sets: [target(40, 10), target(60, 8), target(60, 8), target(60, 8)]),
            .make(exerciseID: id("哑铃肩推"), sets: [target(16, 10), target(16, 10), target(16, 10)]),
            .make(exerciseID: id("绳索下压"), restOverride: RestSetting(workingSeconds: 60, warmupSeconds: 45),
                  sets: [target(25, 12), target(25, 12), target(25, 12)]),
        ])
        let pull = WorkoutTemplate.make(name: "拉", rest: .standard, exercises: [
            .make(exerciseID: id("引体向上"), sets: [target(nil, 8), target(nil, 8), target(nil, 8)]),
            .make(exerciseID: id("杠铃划船"), sets: [target(50, 10), target(50, 10), target(50, 10)]),
            .make(exerciseID: id("哑铃弯举"), sets: [target(10, 12), target(10, 12)]),
        ])
        let legs = WorkoutTemplate.make(name: "腿", rest: RestSetting(workingSeconds: 180, warmupSeconds: 90), exercises: [
            .make(exerciseID: id("杠铃深蹲"), sets: [target(40, 10), target(80, 6), target(80, 6), target(80, 6)]),
            .make(exerciseID: id("罗马尼亚硬拉"), sets: [target(60, 10), target(60, 10), target(60, 10)]),
        ])
        db.templates = [push, pull, legs]

        let pushDay = day(-6)
        let pullDay = day(-4)
        let legDay = day(-2)
        db.workouts = [
            .make(startedAt: legDay, endedAt: legDay.addingTimeInterval(55 * 60), templateID: legs.id, title: legs.name, rest: legs.rest, exercises: [
                .make(exerciseID: id("杠铃深蹲"), sets: [
                    done(40, 10, warmup: true, at: legDay), done(80, 6, at: legDay), done(80, 6, at: legDay), done(80, 5, at: legDay),
                ]),
                .make(exerciseID: id("罗马尼亚硬拉"), sets: [
                    done(60, 10, at: legDay), done(60, 10, at: legDay), done(60, 9, at: legDay),
                ]),
            ]),
            .make(startedAt: pullDay, endedAt: pullDay.addingTimeInterval(48 * 60), templateID: pull.id, title: pull.name, rest: pull.rest, exercises: [
                .make(exerciseID: id("引体向上"), sets: [
                    done(nil, 8, at: pullDay), done(nil, 7, at: pullDay), done(nil, 6, at: pullDay),
                ]),
                .make(exerciseID: id("杠铃划船"), sets: [
                    done(50, 10, at: pullDay), done(50, 10, at: pullDay), done(50, 8, at: pullDay),
                ]),
            ]),
            .make(startedAt: pushDay, endedAt: pushDay.addingTimeInterval(62 * 60), templateID: push.id, title: push.name, rest: push.rest, exercises: [
                .make(exerciseID: id("杠铃卧推"), sets: [
                    done(40, 10, warmup: true, at: pushDay), done(57.5, 8, at: pushDay), done(57.5, 8, at: pushDay), done(57.5, 7, at: pushDay),
                ]),
                .make(exerciseID: id("哑铃肩推"), sets: [
                    done(16, 10, at: pushDay), done(16, 9, at: pushDay), .planned(weightKg: 16, reps: 10),
                ]),
            ]),
        ]

        db.scheduled = [ScheduledWorkout(id: UUID(), date: calendar.startOfDay(for: day(1)), templateID: push.id)]

        db.meals = [
            Meal(id: UUID(), date: day(0, hour: 8), slot: .breakfast, items: [
                .make(name: "燕麦", amount: 50, amountUnit: "g", kcal: 190, proteinG: 6.5, carbsG: 33, fatG: 3.5),
                .make(name: "鸡蛋", amount: 2, amountUnit: "个", kcal: 140, proteinG: 12, carbsG: 1, fatG: 10),
            ]),
            Meal(id: UUID(), date: day(0, hour: 12), slot: .lunch, items: [
                .make(name: "鸡胸肉饭", amount: 1, amountUnit: "份", kcal: 650, proteinG: 45, carbsG: 80, fatG: 15, isEstimated: true),
                .make(name: "拿铁", amount: 1, amountUnit: "杯"),
            ]),
        ]

        db.bodyWeights = [BodyWeightEntry(id: UUID(), date: day(-3, hour: 7), weightKg: 72.5)]
        db.preferences.dailyKcalGoal = 2400
        db.preferences.dailyProteinGoalG = 140
        return db
    }

    /// 后端维护的内置动作库。
    static let builtInExercises: [Exercise] = {
        #if SWIFT_PACKAGE
        let bundle = Bundle.module
        #else
        let bundle = Bundle.main
        #endif
        guard let url = bundle.url(forResource: "exercises", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let exercises = try? JSONDecoder().decode([Exercise].self, from: data)
        else {
            assertionFailure("无法读取 Resources/exercises.json")
            return []
        }
        return exercises
    }()
}

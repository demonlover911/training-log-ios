// 依赖注入：界面只通过这里拿到服务协议。
// 后端完成某个服务后，在 live 里替换对应的 Mock 实现即可，界面代码不用改。

import SwiftUI

@MainActor
struct AppServices {
    var exercises: any ExerciseLibrary
    var workouts: any WorkoutStore
    var templates: any TemplateStore
    var stats: any StatsService
    var restTimer: any RestTimerEngine
    var nutrition: any NutritionStore
    var bodyWeight: any BodyWeightStore
    var preferences: any PreferencesStore
    var importer: any ImportService
    var backup: any BackupService

    static func mock(_ seed: MockDatabase.Seed = .sample) -> AppServices {
        let db = MockDatabase.make(seed)
        return AppServices(
            exercises: MockExerciseLibrary(db: db),
            workouts: MockWorkoutStore(db: db),
            templates: MockTemplateStore(db: db),
            stats: MockStatsService(db: db),
            restTimer: MockRestTimerEngine(db: db),
            nutrition: MockNutritionStore(db: db),
            bodyWeight: MockBodyWeightStore(db: db),
            preferences: MockPreferencesStore(db: db),
            importer: MockImportService(),
            backup: MockBackupService(db: db)
        )
    }

    /// App 实际使用的组合。后端实现未完成前全部为 Mock。
    static func live() -> AppServices {
        .mock(.sample)
    }
}

/// 所有服务协议都标注了 @MainActor，只在主线程访问，跨线程传递这个容器是安全的。
extension AppServices: @unchecked Sendable {}

private struct ServicesKey: EnvironmentKey {
    /// 未注入时（例如漏写 .environment 的预览）退回空数据的 Mock。环境值只在主线程读取。
    static var defaultValue: AppServices {
        MainActor.assumeIsolated { .mock(.empty) }
    }
}

extension EnvironmentValues {
    var services: AppServices {
        get { self[ServicesKey.self] }
        set { self[ServicesKey.self] = newValue }
    }
}

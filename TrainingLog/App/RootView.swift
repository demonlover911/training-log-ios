import SwiftUI

enum AppTab: Hashable {
    case workout, history, nutrition, stats
}

struct RootView: View {
    @Environment(\.services) private var services
    @State private var tab: AppTab = .workout

    var body: some View {
        TabView(selection: $tab) {
            WorkoutHomeView()
                .tabItem { Label("训练", systemImage: "dumbbell") }
                .tag(AppTab.workout)
            HistoryView()
                .tabItem { Label("历史", systemImage: "calendar") }
                .tag(AppTab.history)
            NutritionTodayView()
                .tabItem { Label("饮食", systemImage: "fork.knife") }
                .tag(AppTab.nutrition)
            StatsView()
                .tabItem { Label("统计", systemImage: "chart.bar") }
                .tag(AppTab.stats)
        }
        .safeAreaInset(edge: .top, spacing: 0) {
            if tab != .workout, let workout = services.workouts.activeWorkout {
                ActiveWorkoutBar(workout: workout) { tab = .workout }
            }
        }
    }
}

#Preview("样例数据") {
    RootView().environment(\.services, .mock(.sample))
}

#Preview("空数据") {
    RootView().environment(\.services, .mock(.empty))
}

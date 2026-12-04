import SwiftUI

/// 历史 Tab：按日期列出已完成的训练。日历视图、更正和补录在 M2 实现。
struct HistoryView: View {
    @Environment(\.services) private var services

    var body: some View {
        NavigationStack {
            let range = DateInterval(start: .now.addingTimeInterval(-90 * 86_400), end: .now)
            let workouts = services.workouts.workouts(in: range).filter { !$0.isInProgress }
            Group {
                if workouts.isEmpty {
                    EmptyStateView(title: "还没有训练记录", systemImage: "calendar", message: "完成第一次训练后，会按日期出现在这里")
                } else {
                    List(workouts) { workout in
                        NavigationLink {
                            WorkoutDetailView(workoutID: workout.id)
                        } label: {
                            WorkoutHistoryRow(workout: workout)
                        }
                    }
                }
            }
            .navigationTitle("历史")
        }
    }
}

private struct WorkoutHistoryRow: View {
    @Environment(\.services) private var services
    let workout: Workout

    var body: some View {
        let summary = services.workouts.summary(of: workout)
        let unit = services.preferences.preferences.displayUnit
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline) {
                Text(workout.displayTitle).font(.headline)
                Text(Format.day(workout.startedAt))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Spacer()
                Text(Format.duration(summary.duration))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Text(workout.exercises.compactMap { services.exercises.exercise($0.exerciseID)?.name }.joined(separator: "、"))
                .font(.subheadline)
                .lineLimit(1)
            Text("\(summary.completedWorkingSets) 组 · \(Format.volume(summary.volumeKg, unit: unit))")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 2)
    }
}

struct WorkoutDetailView: View {
    @Environment(\.services) private var services
    let workoutID: UUID

    var body: some View {
        if let workout = services.workouts.workout(workoutID) {
            let unit = services.preferences.preferences.displayUnit
            let summary = services.workouts.summary(of: workout)
            List {
                Section {
                    HStack {
                        StatTile(value: "\(summary.completedWorkingSets)", label: "完成组")
                        StatTile(value: Format.volume(summary.volumeKg, unit: unit), label: "训练容量")
                        StatTile(value: Format.duration(summary.duration), label: "时长")
                    }
                    if summary.hasUncountedBodyweight {
                        Label("有自重组因缺少体重未计入容量", systemImage: "info.circle")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                ForEach(workout.exercises) { item in
                    Section(services.exercises.exercise(item.exerciseID)?.name ?? "未知动作") {
                        ForEach(Array(item.sets.enumerated()), id: \.element.id) { index, set in
                            HStack {
                                Text(set.kind == .warmup ? "热" : "\(index + 1)")
                                    .frame(width: 28, alignment: .leading)
                                    .foregroundStyle(.secondary)
                                Text(Format.weight(set.weightKg, unit: unit))
                                Spacer()
                                Text(set.reps.map { "\($0) 次" } ?? "—")
                                Image(systemName: set.isCompleted ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(set.isCompleted ? Color.accentColor : .secondary)
                            }
                            .monospacedDigit()
                        }
                    }
                }
            }
            .navigationTitle(workout.displayTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    VStack(spacing: 0) {
                        Text(workout.displayTitle).font(.headline)
                        Text(Format.day(workout.startedAt)).font(.caption).foregroundStyle(.secondary)
                    }
                }
            }
        } else {
            EmptyStateView(title: "记录不存在", systemImage: "questionmark", message: "这次训练可能已被删除")
        }
    }
}

#Preview {
    HistoryView().environment(\.services, .mock(.sample))
}

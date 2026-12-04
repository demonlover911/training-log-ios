import SwiftUI

/// 训练中页面的占位：M0 只展示动作和组数，并能结束或放弃。逐组录入、打勾和休息计时在 M1 实现。
struct ActiveWorkoutView: View {
    @Environment(\.services) private var services
    @Environment(\.dismiss) private var dismiss
    let workoutID: UUID
    @State private var confirmDiscard = false

    var body: some View {
        Group {
            if let workout = services.workouts.workout(workoutID), workout.isInProgress {
                List {
                    if workout.exercises.isEmpty {
                        Text("还没有动作。M1 会在这里加入动作库选择。")
                            .foregroundStyle(.secondary)
                    }
                    ForEach(workout.exercises) { item in
                        let completed = item.sets.filter(\.isCompleted).count
                        LabeledContent(
                            services.exercises.exercise(item.exerciseID)?.name ?? "未知动作",
                            value: "\(completed)/\(item.sets.count) 组"
                        )
                    }
                    Section {
                        Button("结束训练") { finish() }
                        Button("放弃训练", role: .destructive) { confirmDiscard = true }
                    }
                }
                .navigationTitle("训练中")
                .confirmationDialog("放弃后本次训练不会保存", isPresented: $confirmDiscard, titleVisibility: .visible) {
                    Button("放弃训练", role: .destructive) { discard() }
                }
            } else {
                EmptyStateView(title: "训练已结束", systemImage: "checkmark.circle", message: "可以在历史里查看这次训练")
            }
        }
    }

    private func finish() {
        try? services.workouts.finish(workoutID, endedAt: .now)
        dismiss()
    }

    private func discard() {
        try? services.workouts.discardActive()
        dismiss()
    }
}

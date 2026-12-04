import SwiftUI

/// 训练中页面的占位：M0 只展示动作和组数，并能结束或放弃。逐组录入、打勾和休息计时在 M1 实现。
struct ActiveWorkoutView: View {
    @Environment(\.services) private var services
    @Environment(\.dismiss) private var dismiss
    let workoutID: UUID
    @State private var confirmDiscard = false
    @State private var errorMessage: String?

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
                .navigationTitle(workout.displayTitle)
                .confirmationDialog("放弃后本次训练不会保存", isPresented: $confirmDiscard, titleVisibility: .visible) {
                    Button("放弃训练", role: .destructive) { discard() }
                }
                .alert("操作失败", isPresented: Binding(get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } })) {
                    Button("好", role: .cancel) {}
                } message: {
                    Text("\(errorMessage ?? "")\n训练仍在进行，可以稍后重试。")
                }
            } else {
                EmptyStateView(title: "训练已结束", systemImage: "checkmark.circle", message: "可以在历史里查看这次训练")
            }
        }
    }

    /// 只有写入成功才退出页面；失败时留在训练中并提示。
    private func finish() {
        perform { try services.workouts.finish(workoutID, endedAt: .now) }
    }

    private func discard() {
        perform { try services.workouts.discardActive() }
    }

    private func perform(_ action: () throws -> Void) {
        do {
            try action()
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

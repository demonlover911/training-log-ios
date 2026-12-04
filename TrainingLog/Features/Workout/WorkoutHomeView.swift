import SwiftUI

/// 训练 Tab 首页：开始训练、模板列表、进行中的训练入口。
/// M0 只接通数据，训练中的录入界面在 M1 实现。
struct WorkoutHomeView: View {
    @Environment(\.services) private var services
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            List {
                if let workout = services.workouts.activeWorkout {
                    Section("进行中") {
                        NavigationLink {
                            ActiveWorkoutView(workoutID: workout.id)
                        } label: {
                            ActiveWorkoutRow(workout: workout)
                        }
                    }
                } else {
                    Section {
                        Button {
                            start(from: nil)
                        } label: {
                            Label("开始训练", systemImage: "play.fill")
                                .font(.headline)
                                .frame(maxWidth: .infinity, minHeight: 44)
                        }
                        .buttonStyle(.borderedProminent)
                        .listRowInsets(EdgeInsets())
                        .listRowBackground(Color.clear)
                    }
                }

                Section("模板") {
                    let templates = services.templates.templates()
                    if templates.isEmpty {
                        Text("保存一次训练为模板后会出现在这里")
                            .foregroundStyle(.secondary)
                    }
                    ForEach(templates) { template in
                        TemplateRow(template: template, canStart: services.workouts.activeWorkout == nil) {
                            start(from: template.id)
                        }
                    }
                }
            }
            .navigationTitle("训练")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    NavigationLink {
                        SettingsView()
                    } label: {
                        Image(systemName: "gearshape")
                    }
                    .accessibilityLabel("设置")
                }
            }
            .alert("操作失败", isPresented: .constant(errorMessage != nil)) {
                Button("好") { errorMessage = nil }
            } message: {
                Text(errorMessage ?? "")
            }
        }
    }

    private func start(from templateID: UUID?) {
        do {
            _ = try services.workouts.startWorkout(from: templateID)
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

private struct ActiveWorkoutRow: View {
    @Environment(\.services) private var services
    let workout: Workout

    var body: some View {
        let summary = services.workouts.summary(of: workout)
        VStack(alignment: .leading, spacing: 4) {
            TimelineView(.periodic(from: workout.startedAt, by: 60)) { context in
                Text("\(workout.displayTitle) · 已训练 \(Format.duration(context.date.timeIntervalSince(workout.startedAt)))")
                    .font(.headline)
            }
            Text("\(workout.exercises.count) 个动作 · 完成 \(summary.completedWorkingSets) 组")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 4)
    }
}

private struct TemplateRow: View {
    @Environment(\.services) private var services
    let template: WorkoutTemplate
    let canStart: Bool
    let onStart: () -> Void

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(template.name).font(.body.weight(.medium))
                Text(exerciseNames)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer()
            Button("开练", action: onStart)
                .buttonStyle(.bordered)
                .disabled(!canStart)
        }
        .padding(.vertical, 2)
    }

    private var exerciseNames: String {
        template.exercises
            .compactMap { services.exercises.exercise($0.exerciseID)?.name }
            .joined(separator: "、")
    }
}

#Preview {
    WorkoutHomeView().environment(\.services, .mock(.sample))
}

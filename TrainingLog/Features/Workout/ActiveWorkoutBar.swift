import SwiftUI

/// 有进行中的训练时显示在其他 Tab 顶部，点按回到训练。
struct ActiveWorkoutBar: View {
    let workout: Workout
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 8) {
                Image(systemName: "figure.strengthtraining.traditional")
                TimelineView(.periodic(from: workout.startedAt, by: 1)) { context in
                    Text("训练中 · \(Duration.seconds(context.date.timeIntervalSince(workout.startedAt)).formatted(.time(pattern: .minuteSecond)))")
                        .monospacedDigit()
                }
                Spacer()
                Text("返回")
                Image(systemName: "chevron.right")
            }
            .font(.subheadline.weight(.medium))
            .padding(.horizontal, 16)
            .frame(minHeight: 44)
            .foregroundStyle(.white)
            .background(Color.accentColor)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("训练进行中，返回训练")
    }
}

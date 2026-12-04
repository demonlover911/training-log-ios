import SwiftUI

/// 统计 Tab：本周概览和肌群组数。单动作页和跳转原始记录在 M2 实现。
struct StatsView: View {
    @Environment(\.services) private var services

    var body: some View {
        NavigationStack {
            let week = services.stats.weeklySummary(containing: .now)
            let unit = services.preferences.preferences.displayUnit
            List {
                Section("本周 · \(week.weekStart.formatted(.dateTime.month().day())) 起") {
                    HStack {
                        StatTile(value: "\(week.workoutCount)", label: "训练次数")
                        StatTile(value: "\(week.completedWorkingSets)", label: "完成组")
                        StatTile(value: Format.volume(week.volumeKg, unit: unit), label: "训练容量")
                    }
                }
                Section("肌群组数") {
                    if week.setsByMuscle.isEmpty {
                        Text("本周还没有完成的正式组").foregroundStyle(.secondary)
                    }
                    ForEach(week.setsByMuscle.sorted { $0.value > $1.value }, id: \.key) { muscle, sets in
                        LabeledContent(muscle.title, value: "\(sets) 组")
                    }
                }
            }
            .navigationTitle("统计")
        }
    }
}

#Preview {
    StatsView().environment(\.services, .mock(.sample))
}

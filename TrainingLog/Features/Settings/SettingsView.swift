import SwiftUI

/// 设置：偏好已可修改；体重录入、通知权限、导出与恢复在后续阶段接入。
struct SettingsView: View {
    @Environment(\.services) private var services

    var body: some View {
        let prefs = services.preferences.preferences
        Form {
            Section("训练") {
                Picker("重量单位", selection: binding(\.displayUnit)) {
                    ForEach([WeightUnit.kg, .lb], id: \.self) { Text($0.title).tag($0) }
                }
                Stepper("正式组休息 \(prefs.defaultRest.workingSeconds) 秒",
                        value: binding(\.defaultRest.workingSeconds), in: 15...600, step: 15)
                Stepper("热身组休息 \(prefs.defaultRest.warmupSeconds) 秒",
                        value: binding(\.defaultRest.warmupSeconds), in: 15...600, step: 15)
                Toggle("每周从周一开始", isOn: binding(\.weekStartsOnMonday))
            }

            Section("营养目标") {
                GoalField(title: "每日热量", unit: "kcal", value: binding(\.dailyKcalGoal))
                GoalField(title: "每日蛋白质", unit: "g", value: binding(\.dailyProteinGoalG))
            }

            Section("体重") {
                if let latest = services.bodyWeight.latest(onOrBefore: .now) {
                    LabeledContent("最近一次", value: "\(Format.weight(latest.weightKg, unit: prefs.displayUnit)) · \(Format.day(latest.date))")
                } else {
                    Text("还没有体重记录，自重动作暂不计入训练容量")
                        .foregroundStyle(.secondary)
                }
            }

            Section("数据") {
                Text("导出与恢复（M4）").foregroundStyle(.secondary)
            }
        }
        .navigationTitle("设置")
    }

    private func binding<Value>(_ keyPath: WritableKeyPath<UserPreferences, Value>) -> Binding<Value> {
        Binding(
            get: { services.preferences.preferences[keyPath: keyPath] },
            set: { newValue in
                var prefs = services.preferences.preferences
                prefs[keyPath: keyPath] = newValue
                try? services.preferences.update(prefs)
            }
        )
    }
}

private struct GoalField: View {
    let title: String
    let unit: String
    @Binding var value: Double?

    var body: some View {
        LabeledContent(title) {
            HStack(spacing: 4) {
                TextField("未设置", value: $value, format: .number)
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.trailing)
                Text(unit).foregroundStyle(.secondary)
            }
        }
    }
}

#Preview {
    NavigationStack { SettingsView() }.environment(\.services, .mock(.sample))
}

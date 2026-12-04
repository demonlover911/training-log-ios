import SwiftUI

/// 饮食 Tab：今日汇总和各餐。录入、复用和历史在 M3 实现。
struct NutritionTodayView: View {
    @Environment(\.services) private var services

    var body: some View {
        NavigationStack {
            let today = Date.now
            let daily = services.nutrition.daily(on: today)
            let meals = services.nutrition.meals(on: today)
            let prefs = services.preferences.preferences
            List {
                Section {
                    GoalRow(title: "热量", value: daily.kcal, goal: prefs.dailyKcalGoal, unit: "kcal")
                    GoalRow(title: "蛋白质", value: daily.proteinG, goal: prefs.dailyProteinGoalG, unit: "g")
                    if daily.hasMissingValues {
                        Label("有食物缺少营养值，未计入合计", systemImage: "exclamationmark.circle")
                            .font(.caption)
                            .foregroundStyle(.orange)
                    }
                    if daily.hasEstimatedValues {
                        Label("含估算值", systemImage: "wand.and.stars")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                ForEach(MealSlot.allCases, id: \.self) { slot in
                    let slotMeals = meals.filter { $0.slot == slot }
                    Section(slot.title) {
                        if slotMeals.isEmpty {
                            Text("未记录").foregroundStyle(.secondary)
                        }
                        ForEach(slotMeals.flatMap(\.items)) { item in
                            FoodItemRow(item: item)
                        }
                    }
                }
            }
            .navigationTitle("今日饮食")
        }
    }
}

private struct GoalRow: View {
    let title: String
    let value: Double
    let goal: Double?
    let unit: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(title).font(.headline)
                Spacer()
                Text(goal.map { "\(Format.nutrient(value, unit: "")) / \(Format.nutrient($0, unit: unit))" } ?? Format.nutrient(value, unit: unit))
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
            if let goal, goal > 0 {
                ProgressView(value: min(value, goal), total: goal)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

private struct FoodItemRow: View {
    let item: FoodItem

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(item.name)
                if let amount = item.amount {
                    Text("\(amount.formatted(.number.precision(.fractionLength(0...1)))) \(item.amountUnit ?? "")")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer()
            if let kcal = item.kcal {
                Text((item.isEstimated ? "约 " : "") + Format.nutrient(kcal, unit: "kcal"))
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            } else {
                Text("待补").foregroundStyle(.orange)
            }
        }
    }
}

#Preview {
    NutritionTodayView().environment(\.services, .mock(.sample))
}

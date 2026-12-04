// 领域枚举的中文显示名。只在界面层使用，不进入 Domain。

import Foundation

extension MuscleGroup {
    var title: String {
        switch self {
        case .chest: "胸"
        case .back: "背"
        case .shoulders: "肩"
        case .biceps: "二头"
        case .triceps: "三头"
        case .quads: "股四头"
        case .hamstrings: "腘绳肌"
        case .glutes: "臀"
        case .calves: "小腿"
        case .core: "核心"
        case .fullBody: "全身"
        }
    }
}

extension Equipment {
    var title: String {
        switch self {
        case .barbell: "杠铃"
        case .dumbbell: "哑铃"
        case .machine: "器械"
        case .cable: "绳索"
        case .bodyweight: "自重"
        case .kettlebell: "壶铃"
        case .band: "弹力带"
        case .other: "其他"
        }
    }
}

extension MealSlot {
    var title: String {
        switch self {
        case .breakfast: "早餐"
        case .lunch: "午餐"
        case .dinner: "晚餐"
        case .snack: "加餐"
        }
    }
}

extension SetKind {
    var title: String {
        switch self {
        case .warmup: "热身"
        case .working: "正式"
        }
    }
}

extension WeightUnit {
    var title: String { rawValue }
}

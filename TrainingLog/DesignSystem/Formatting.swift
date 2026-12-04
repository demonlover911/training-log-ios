import Foundation

enum Format {
    static let poundsPerKilogram = 2.204_622_621_8

    /// 按显示单位格式化重量，去掉多余的小数位。kg 存储值在这里换算。
    static func weight(_ kg: Double?, unit: WeightUnit, showUnit: Bool = true) -> String {
        guard let kg else { return "—" }
        let value = unit == .kg ? kg : kg * poundsPerKilogram
        let text = value.formatted(.number.precision(.fractionLength(0...1)))
        return showUnit ? "\(text) \(unit.title)" : text
    }

    /// 训练容量，大于一万时用「万」。
    static func volume(_ kg: Double, unit: WeightUnit) -> String {
        let value = unit == .kg ? kg : kg * poundsPerKilogram
        if value >= 10_000 {
            return "\((value / 10_000).formatted(.number.precision(.fractionLength(0...1)))) 万 \(unit.title)"
        }
        return "\(value.formatted(.number.precision(.fractionLength(0)))) \(unit.title)"
    }

    static func duration(_ interval: TimeInterval) -> String {
        let minutes = max(0, Int(interval / 60))
        return minutes >= 60 ? "\(minutes / 60) 小时 \(minutes % 60) 分" : "\(minutes) 分钟"
    }

    static func nutrient(_ value: Double, unit: String) -> String {
        "\(value.formatted(.number.precision(.fractionLength(0)))) \(unit)"
    }

    static func day(_ date: Date) -> String {
        date.formatted(.dateTime.month().day().weekday(.abbreviated))
    }
}

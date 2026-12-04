import Foundation

enum MealSlot: String, Codable, CaseIterable, Hashable, Sendable {
    case breakfast, lunch, dinner, snack
}

struct FoodItem: Identifiable, Hashable, Codable, Sendable {
    var id: UUID
    var name: String
    var amount: Double?
    var amountUnit: String?
    var kcal: Double?
    var proteinG: Double?
    var carbsG: Double?
    var fatG: Double?
    var isEstimated: Bool
}

struct Meal: Identifiable, Hashable, Codable, Sendable {
    var id: UUID
    var date: Date
    var slot: MealSlot
    var items: [FoodItem]
}

struct BodyWeightEntry: Identifiable, Hashable, Codable, Sendable {
    var id: UUID
    var date: Date
    var weightKg: Double
}

struct UserPreferences: Hashable, Codable, Sendable {
    var displayUnit: WeightUnit
    var defaultRest: RestSetting
    var weekStartsOnMonday: Bool
    var dailyKcalGoal: Double?
    var dailyProteinGoalG: Double?
}

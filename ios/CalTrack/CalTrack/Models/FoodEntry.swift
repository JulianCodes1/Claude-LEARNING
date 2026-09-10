import Foundation
import SwiftData

enum Meal: String, Codable, CaseIterable, Identifiable {
    case breakfast, lunch, dinner, snack

    var id: String { rawValue }

    var label: String {
        switch self {
        case .breakfast: "Breakfast"
        case .lunch: "Lunch"
        case .dinner: "Dinner"
        case .snack: "Snacks"
        }
    }

    var symbol: String {
        switch self {
        case .breakfast: "sunrise.fill"
        case .lunch: "sun.max.fill"
        case .dinner: "moon.stars.fill"
        case .snack: "carrot.fill"
        }
    }

    /// Meal guessed from the time of day, used to pre-fill the editor.
    static func suggested(for date: Date, calendar: Calendar = .current) -> Meal {
        switch calendar.component(.hour, from: date) {
        case 0..<11: .breakfast
        case 11..<16: .lunch
        case 16..<22: .dinner
        default: .snack
        }
    }
}

/// A single logged food. All nutrient values are stored *per serving*; the
/// totals multiply by `servings`.
@Model
final class FoodEntry {
    var uuid: UUID = UUID()
    var name: String = ""
    var caloriesPerServing: Double = 0
    var proteinPerServing: Double = 0
    var carbsPerServing: Double = 0
    var fatPerServing: Double = 0
    var servings: Double = 1
    var meal: Meal = Meal.snack
    /// When the food was eaten. The day component groups entries in the UI.
    var date: Date = Date()
    var isFavorite: Bool = false
    var createdAt: Date = Date()

    init(
        name: String = "",
        caloriesPerServing: Double = 0,
        proteinPerServing: Double = 0,
        carbsPerServing: Double = 0,
        fatPerServing: Double = 0,
        servings: Double = 1,
        meal: Meal = .snack,
        date: Date = Date(),
        isFavorite: Bool = false
    ) {
        self.uuid = UUID()
        self.name = name
        self.caloriesPerServing = caloriesPerServing
        self.proteinPerServing = proteinPerServing
        self.carbsPerServing = carbsPerServing
        self.fatPerServing = fatPerServing
        self.servings = servings
        self.meal = meal
        self.date = date
        self.isFavorite = isFavorite
        self.createdAt = Date()
    }

    var calories: Double { caloriesPerServing * servings }
    var protein: Double { proteinPerServing * servings }
    var carbs: Double { carbsPerServing * servings }
    var fat: Double { fatPerServing * servings }
}

/// Running totals for a set of food entries.
struct NutritionTotals {
    var calories: Double = 0
    var protein: Double = 0
    var carbs: Double = 0
    var fat: Double = 0

    init() {}

    init(_ entries: some Sequence<FoodEntry>) {
        for entry in entries {
            calories += entry.calories
            protein += entry.protein
            carbs += entry.carbs
            fat += entry.fat
        }
    }

    var isEmpty: Bool { calories == 0 && protein == 0 && carbs == 0 && fat == 0 }
}

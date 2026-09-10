import Foundation
import SwiftData

/// First-launch content: the default categories, plus a handful of events and
/// food entries so the app isn't an empty grid on day one.
enum SampleData {

    static func seedIfNeeded(in context: ModelContext) {
        let defaults = UserDefaults.standard
        guard !defaults.bool(forKey: SettingsKey.hasSeededData) else { return }
        defaults.set(true, forKey: SettingsKey.hasSeededData)

        let categories = seedCategories(in: context)
        seedEvents(in: context, categories: categories)
        seedFood(in: context)
        try? context.save()
    }

    @discardableResult
    static func seedCategories(in context: ModelContext) -> [EventCategory] {
        let existing = (try? context.fetch(FetchDescriptor<EventCategory>())) ?? []
        guard existing.isEmpty else { return existing }

        let categories = EventCategory.defaults.enumerated().map { index, item in
            EventCategory(name: item.name, colorHex: item.colorHex, sortIndex: index)
        }
        categories.forEach { context.insert($0) }
        return categories
    }

    private static func seedEvents(in context: ModelContext, categories: [EventCategory]) {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())

        func date(dayOffset: Int, hour: Int, minute: Int = 0) -> Date {
            let day = calendar.date(byAdding: .day, value: dayOffset, to: today) ?? today
            return calendar.date(bySettingHour: hour, minute: minute, second: 0, of: day) ?? day
        }

        func category(_ name: String) -> EventCategory? {
            categories.first { $0.name == name }
        }

        let events: [CalendarEvent] = [
            CalendarEvent(
                title: "Morning run",
                notes: "Easy 5k around the park.",
                startDate: date(dayOffset: 0, hour: 7),
                endDate: date(dayOffset: 0, hour: 7, minute: 45),
                recurrence: .weekdays,
                alert: .fifteenMinutes,
                category: category("Health")
            ),
            CalendarEvent(
                title: "Team standup",
                location: "Zoom",
                startDate: date(dayOffset: 0, hour: 9, minute: 30),
                endDate: date(dayOffset: 0, hour: 9, minute: 45),
                recurrence: .weekdays,
                alert: .fiveMinutes,
                category: category("Work")
            ),
            CalendarEvent(
                title: "Grocery run",
                notes: "Chicken, oats, greek yoghurt, berries.",
                startDate: date(dayOffset: 1, hour: 18),
                endDate: date(dayOffset: 1, hour: 19),
                category: category("Personal")
            ),
            CalendarEvent(
                title: "Dinner with Sam",
                location: "Trattoria Rossa",
                startDate: date(dayOffset: 2, hour: 19, minute: 30),
                endDate: date(dayOffset: 2, hour: 21, minute: 30),
                alert: .oneHour,
                category: category("Social")
            ),
            CalendarEvent(
                title: "Dentist",
                startDate: date(dayOffset: 5, hour: 11),
                endDate: date(dayOffset: 5, hour: 12),
                alert: .oneDay,
                category: category("Health")
            ),
        ]
        events.forEach { context.insert($0) }
    }

    private static func seedFood(in context: ModelContext) {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())

        func at(_ hour: Int, dayOffset: Int = 0) -> Date {
            let day = calendar.date(byAdding: .day, value: dayOffset, to: today) ?? today
            return calendar.date(bySettingHour: hour, minute: 0, second: 0, of: day) ?? day
        }

        let entries: [FoodEntry] = [
            FoodEntry(name: "Oats with berries", caloriesPerServing: 340, proteinPerServing: 12,
                      carbsPerServing: 58, fatPerServing: 7, meal: .breakfast, date: at(8), isFavorite: true),
            FoodEntry(name: "Greek yoghurt", caloriesPerServing: 130, proteinPerServing: 17,
                      carbsPerServing: 9, fatPerServing: 3, meal: .breakfast, date: at(8), isFavorite: true),
            FoodEntry(name: "Chicken & rice bowl", caloriesPerServing: 620, proteinPerServing: 45,
                      carbsPerServing: 72, fatPerServing: 15, meal: .lunch, date: at(13), isFavorite: true),
            FoodEntry(name: "Banana", caloriesPerServing: 105, proteinPerServing: 1,
                      carbsPerServing: 27, fatPerServing: 0, meal: .snack, date: at(16), isFavorite: true),
        ]
        entries.forEach { context.insert($0) }

        // A little history so the Insights charts have something to draw.
        for offset in 1...6 {
            let calories = Double(1650 + (offset * 97) % 520)
            let entry = FoodEntry(
                name: "Logged meals",
                caloriesPerServing: calories,
                proteinPerServing: calories * 0.25 / 4,
                carbsPerServing: calories * 0.45 / 4,
                fatPerServing: calories * 0.30 / 9,
                meal: .dinner,
                date: at(19, dayOffset: -offset)
            )
            context.insert(entry)
        }
    }
}

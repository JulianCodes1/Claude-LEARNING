import Foundation
import SwiftUI

/// Keys for everything stored in `UserDefaults`. Centralised so views can use
/// `@AppStorage` without stringly-typed drift.
enum SettingsKey {
    static let dailyCalorieGoal = "settings.dailyCalorieGoal"
    static let proteinGoal = "settings.proteinGoal"
    static let carbGoal = "settings.carbGoal"
    static let fatGoal = "settings.fatGoal"
    static let firstWeekday = "settings.firstWeekday"
    static let showWeekNumbers = "settings.showWeekNumbers"
    static let defaultAlert = "settings.defaultAlert"
    static let hasSeededData = "settings.hasSeededData"
}

enum SettingsDefault {
    static let dailyCalorieGoal: Double = 2000
    static let proteinGoal: Double = 130
    static let carbGoal: Double = 220
    static let fatGoal: Double = 65
}

/// Shared, cross-tab state. The selected date lives here so that picking a day
/// on the calendar also moves the calorie log to that day.
@Observable
final class AppState {
    var selectedDate: Date
    var visibleMonth: Date

    init(date: Date = Date(), calendar: Calendar = .current) {
        let today = calendar.startOfDay(for: date)
        self.selectedDate = today
        self.visibleMonth = calendar.startOfMonth(for: today)
    }

    func select(_ date: Date, calendar: Calendar = .current) {
        selectedDate = calendar.startOfDay(for: date)
        visibleMonth = calendar.startOfMonth(for: date)
    }

    func goToToday(calendar: Calendar = .current) {
        select(Date(), calendar: calendar)
    }
}

/// Builds the calendar used everywhere in the app, honouring the user's
/// "first day of week" preference. Views read the preference with `@AppStorage`
/// so that changing it re-renders them.
enum AppCalendar {
    static func make(firstWeekday: Int) -> Calendar {
        var calendar = Calendar.current
        if (1...7).contains(firstWeekday) { calendar.firstWeekday = firstWeekday }
        return calendar
    }
}

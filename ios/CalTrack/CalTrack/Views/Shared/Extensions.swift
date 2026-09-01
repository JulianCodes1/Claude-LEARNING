import Foundation
import SwiftUI

extension Calendar {
    func startOfMonth(for date: Date) -> Date {
        dateInterval(of: .month, for: date)?.start ?? startOfDay(for: date)
    }

    func endOfDay(for date: Date) -> Date {
        let next = self.date(byAdding: .day, value: 1, to: startOfDay(for: date)) ?? date
        return next.addingTimeInterval(-1)
    }

    func isSameDay(_ lhs: Date, _ rhs: Date) -> Bool {
        isDate(lhs, inSameDayAs: rhs)
    }

    /// Every day shown in a month grid, including the leading/trailing days that
    /// pad the first and last weeks.
    func monthGridDays(for month: Date) -> [Date] {
        guard let monthInterval = dateInterval(of: .month, for: month),
              let firstWeek = dateInterval(of: .weekOfMonth, for: monthInterval.start),
              let lastWeek = dateInterval(of: .weekOfMonth, for: monthInterval.end.addingTimeInterval(-1))
        else { return [] }

        var days: [Date] = []
        var cursor = firstWeek.start
        while cursor < lastWeek.end, days.count < 42 {
            days.append(startOfDay(for: cursor))
            guard let next = date(byAdding: .day, value: 1, to: cursor) else { break }
            cursor = next
        }
        return days
    }

    /// The seven days of the week containing `date`, honouring `firstWeekday`.
    func weekDays(containing date: Date) -> [Date] {
        guard let week = dateInterval(of: .weekOfYear, for: date) else { return [startOfDay(for: date)] }
        return (0..<7).compactMap { self.date(byAdding: .day, value: $0, to: week.start) }
            .map { startOfDay(for: $0) }
    }

    /// Weekday initials rotated so they line up with `firstWeekday`.
    var orderedWeekdaySymbols: [String] {
        let symbols = veryShortWeekdaySymbols
        let offset = firstWeekday - 1
        guard offset > 0, offset < symbols.count else { return symbols }
        return Array(symbols[offset...] + symbols[..<offset])
    }
}

extension Color {
    /// Creates a color from a six-digit RGB hex string, falling back to blue.
    init(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var value: UInt64 = 0
        guard Scanner(string: cleaned).scanHexInt64(&value), cleaned.count == 6 else {
            self = .blue
            return
        }
        self.init(
            .sRGB,
            red: Double((value & 0xFF0000) >> 16) / 255,
            green: Double((value & 0x00FF00) >> 8) / 255,
            blue: Double(value & 0x0000FF) / 255
        )
    }

    /// The palette offered when creating or editing a category.
    static let categoryHexOptions = [
        "FF5A5F", "FF9F0A", "FFD60A", "30D158", "0A84FF",
        "5E5CE6", "BF5AF2", "FF375F", "64D2FF", "8E8E93",
    ]
}

extension Double {
    /// Whole-number formatting for calories ("1,842").
    var calorieText: String {
        formatted(.number.precision(.fractionLength(0)).grouping(.automatic))
    }

    /// Compact gram formatting that drops a trailing ".0" ("42 g", "1.5 g").
    var gramText: String {
        let rounded = (self * 10).rounded() / 10
        let digits = rounded == rounded.rounded() ? 0 : 1
        return rounded.formatted(.number.precision(.fractionLength(digits)))
    }

    /// Servings shown as "1", "1.5", "0.75".
    var servingText: String {
        let rounded = (self * 100).rounded() / 100
        return rounded.formatted(.number.precision(.fractionLength(rounded == rounded.rounded() ? 0 : 2)))
    }
}

extension DateFormatter {
    static let monthAndYear: DateFormatter = {
        let formatter = DateFormatter()
        formatter.setLocalizedDateFormatFromTemplate("MMMMy")
        return formatter
    }()
}

extension EventOccurrence {
    /// "9:30 AM – 10:15 AM", or "all-day".
    func timeText(calendar: Calendar = .current) -> String {
        if event.isAllDay { return "all-day" }
        let startText = start.formatted(date: .omitted, time: .shortened)
        let endText = end.formatted(date: .omitted, time: .shortened)
        if calendar.isSameDay(start, end) { return "\(startText) – \(endText)" }
        return "\(startText) – \(end.formatted(.dateTime.month().day())) \(endText)"
    }
}

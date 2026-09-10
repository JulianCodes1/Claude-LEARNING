import SwiftUI
import UIKit

/// The month grid: a row of weekday initials over six weeks of day cells.
struct MonthGridView: View {
    let month: Date
    let selectedDate: Date
    let calendar: Calendar
    /// Category colors of the events on each day, capped at four.
    let dayColors: [Date: [Color]]
    /// Fraction of the calorie goal reached on each day (may exceed 1).
    let calorieProgress: [Date: Double]
    let onSelect: (Date) -> Void

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 2), count: 7)

    var body: some View {
        VStack(spacing: 6) {
            HStack(spacing: 2) {
                ForEach(Array(calendar.orderedWeekdaySymbols.enumerated()), id: \.offset) { _, symbol in
                    Text(symbol)
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity)
                }
            }

            LazyVGrid(columns: columns, spacing: 2) {
                ForEach(calendar.monthGridDays(for: month), id: \.self) { day in
                    DayCell(
                        day: day,
                        isSelected: calendar.isSameDay(day, selectedDate),
                        isToday: calendar.isDateInToday(day),
                        isInMonth: calendar.isDate(day, equalTo: month, toGranularity: .month),
                        colors: dayColors[day] ?? [],
                        calorieProgress: calorieProgress[day] ?? 0,
                        calendar: calendar
                    )
                    .contentShape(Rectangle())
                    .onTapGesture { onSelect(day) }
                }
            }
        }
    }
}

private struct DayCell: View {
    let day: Date
    let isSelected: Bool
    let isToday: Bool
    let isInMonth: Bool
    let colors: [Color]
    let calorieProgress: Double
    let calendar: Calendar

    var body: some View {
        VStack(spacing: 4) {
            Text(day.formatted(.dateTime.day()))
                .font(.callout.weight(isToday ? .bold : .regular))
                .foregroundStyle(numberColor)
                .frame(width: 32, height: 32)
                .background {
                    if isSelected {
                        Circle().fill(isToday ? Color.accentColor : Color.primary)
                    } else if isToday {
                        Circle().fill(Color.accentColor.opacity(0.15))
                    }
                }

            HStack(spacing: 3) {
                ForEach(Array(colors.prefix(4).enumerated()), id: \.offset) { _, color in
                    Circle().fill(color).frame(width: 5, height: 5)
                }
            }
            .frame(height: 5)

            CalorieBar(progress: calorieProgress)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 4)
        .opacity(isInMonth ? 1 : 0.35)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityLabel)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var numberColor: Color {
        if isSelected { return isToday ? .white : Color(uiColor: .systemBackground) }
        if isToday { return .accentColor }
        return .primary
    }

    private var accessibilityLabel: String {
        var parts = [day.formatted(.dateTime.weekday(.wide).month(.wide).day())]
        if isToday { parts.append("Today") }
        if !colors.isEmpty { parts.append("\(colors.count) event\(colors.count == 1 ? "" : "s")") }
        if calorieProgress > 0 { parts.append("\(Int(calorieProgress * 100))% of calorie goal") }
        return parts.joined(separator: ", ")
    }
}

/// A hairline under each day showing how much of the calorie goal was logged.
/// It turns amber once the goal is exceeded.
private struct CalorieBar: View {
    let progress: Double

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.secondary.opacity(progress > 0 ? 0.15 : 0))
                Capsule()
                    .fill(progress > 1 ? Color.orange : Color.green)
                    .frame(width: proxy.size.width * min(progress, 1))
            }
        }
        .frame(height: 3)
        .padding(.horizontal, 6)
    }
}

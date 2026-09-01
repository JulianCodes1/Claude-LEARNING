import SwiftUI
import SwiftData
import Charts

struct InsightsScreen: View {
    enum TrendRange: Int, CaseIterable, Identifiable {
        case week = 7
        case month = 30
        case quarter = 90

        var id: Int { rawValue }
        var label: String {
            switch self {
            case .week: "7 days"
            case .month: "30 days"
            case .quarter: "90 days"
            }
        }
    }

    @Query private var foodEntries: [FoodEntry]
    @Query private var events: [CalendarEvent]

    @AppStorage(SettingsKey.firstWeekday) private var firstWeekday = Calendar.current.firstWeekday
    @AppStorage(SettingsKey.dailyCalorieGoal) private var calorieGoal = SettingsDefault.dailyCalorieGoal

    @State private var range: TrendRange = .week

    private var calendar: Calendar { AppCalendar.make(firstWeekday: firstWeekday) }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Picker("Range", selection: $range) {
                        ForEach(TrendRange.allCases) { option in
                            Text(option.label).tag(option)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                Section("Calories per day") {
                    if loggedDays.isEmpty {
                        ContentUnavailableView(
                            "No food logged",
                            systemImage: "chart.bar",
                            description: Text("Log meals in the Calories tab to see trends here.")
                        )
                    } else {
                        Chart {
                            ForEach(dailyTotals, id: \.day) { item in
                                BarMark(
                                    x: .value("Day", item.day, unit: .day),
                                    y: .value("Calories", item.calories)
                                )
                                .foregroundStyle(item.calories > calorieGoal ? Color.orange : Color.green)
                                .cornerRadius(3)
                            }
                            if calorieGoal > 0 {
                                RuleMark(y: .value("Goal", calorieGoal))
                                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))
                                    .foregroundStyle(.secondary)
                                    .annotation(position: .top, alignment: .leading) {
                                        Text("Goal \(calorieGoal.calorieText)")
                                            .font(.caption2)
                                            .foregroundStyle(.secondary)
                                    }
                            }
                        }
                        .chartYAxisLabel("kcal")
                        .frame(height: 220)
                        .padding(.vertical, 8)
                    }
                }

                Section("Summary") {
                    StatRow(title: "Daily average", value: "\(averageCalories.calorieText) kcal")
                    StatRow(title: "Days logged", value: "\(loggedDays.count) of \(range.rawValue)")
                    StatRow(title: "Days at or under goal", value: "\(daysUnderGoal)")
                    StatRow(title: "Current streak under goal", value: "\(currentStreak) day\(currentStreak == 1 ? "" : "s")")
                    StatRow(title: "Events scheduled", value: "\(eventCount)")
                }

                if !macroTotals.isEmpty {
                    Section("Where the calories came from") {
                        Chart(macroSlices, id: \.name) { slice in
                            SectorMark(
                                angle: .value("Calories", slice.calories),
                                innerRadius: .ratio(0.6),
                                angularInset: 1.5
                            )
                            .foregroundStyle(slice.color)
                            .cornerRadius(4)
                        }
                        .frame(height: 200)
                        .padding(.vertical, 8)

                        ForEach(macroSlices, id: \.name) { slice in
                            HStack {
                                Circle().fill(slice.color).frame(width: 10, height: 10)
                                Text(slice.name)
                                Spacer()
                                Text("\(slice.grams.gramText) g · \(percentText(slice.calories))")
                                    .foregroundStyle(.secondary)
                                    .monospacedDigit()
                            }
                            .font(.subheadline)
                        }
                    }
                }
            }
            .navigationTitle("Insights")
        }
    }

    // MARK: - Data

    private var interval: DateInterval {
        let end = calendar.endOfDay(for: Date())
        let start = calendar.startOfDay(
            for: calendar.date(byAdding: .day, value: -(range.rawValue - 1), to: Date()) ?? Date()
        )
        return DateInterval(start: start, end: end)
    }

    private var entriesInRange: [FoodEntry] {
        foodEntries.filter { interval.contains($0.date) }
    }

    /// One bucket per day in the range, including days with nothing logged so
    /// the chart keeps an even axis.
    private var dailyTotals: [(day: Date, calories: Double)] {
        let grouped = Dictionary(grouping: entriesInRange) { calendar.startOfDay(for: $0.date) }
        return (0..<range.rawValue).compactMap { offset in
            guard let day = calendar.date(byAdding: .day, value: -offset, to: calendar.startOfDay(for: Date()))
            else { return nil }
            let calories = grouped[day]?.reduce(0) { $0 + $1.calories } ?? 0
            return (day: day, calories: calories)
        }
        .sorted { $0.day < $1.day }
    }

    private var loggedDays: [(day: Date, calories: Double)] {
        dailyTotals.filter { $0.calories > 0 }
    }

    private var averageCalories: Double {
        guard !loggedDays.isEmpty else { return 0 }
        return loggedDays.reduce(0) { $0 + $1.calories } / Double(loggedDays.count)
    }

    private var daysUnderGoal: Int {
        loggedDays.filter { $0.calories <= calorieGoal }.count
    }

    /// Consecutive logged days ending today (or yesterday) that stayed at or
    /// under the goal.
    private var currentStreak: Int {
        var streak = 0
        for item in dailyTotals.reversed() {
            if item.calories == 0 {
                if calendar.isDateInToday(item.day) { continue }
                break
            }
            if item.calories <= calorieGoal { streak += 1 } else { break }
        }
        return streak
    }

    private var eventCount: Int {
        RecurrenceEngine.occurrences(for: events, in: interval, calendar: calendar).count
    }

    private var macroTotals: NutritionTotals { NutritionTotals(entriesInRange) }

    private var macroSlices: [(name: String, grams: Double, calories: Double, color: Color)] {
        [
            ("Protein", macroTotals.protein, macroTotals.protein * 4, Color.blue),
            ("Carbs", macroTotals.carbs, macroTotals.carbs * 4, Color.purple),
            ("Fat", macroTotals.fat, macroTotals.fat * 9, Color.pink),
        ].filter { $0.calories > 0 }
    }

    private func percentText(_ calories: Double) -> String {
        let total = macroSlices.reduce(0) { $0 + $1.calories }
        guard total > 0 else { return "0%" }
        return "\(Int((calories / total * 100).rounded()))%"
    }
}

struct StatRow: View {
    let title: String
    let value: String

    var body: some View {
        HStack {
            Text(title)
            Spacer()
            Text(value).foregroundStyle(.secondary).monospacedDigit()
        }
    }
}

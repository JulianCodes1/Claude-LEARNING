import SwiftUI
import SwiftData

/// Everything logged on one day: the goal ring, macro bars and the four meal
/// sections. Owns its own query so changing the day re-fetches from the store.
struct DayCaloriesView: View {
    let date: Date
    let calendar: Calendar
    let onAdd: (Meal) -> Void
    let onQuickAdd: (Meal) -> Void
    let onEdit: (FoodEntry) -> Void

    @Environment(\.modelContext) private var context
    @Query private var entries: [FoodEntry]

    @AppStorage(SettingsKey.dailyCalorieGoal) private var calorieGoal = SettingsDefault.dailyCalorieGoal
    @AppStorage(SettingsKey.proteinGoal) private var proteinGoal = SettingsDefault.proteinGoal
    @AppStorage(SettingsKey.carbGoal) private var carbGoal = SettingsDefault.carbGoal
    @AppStorage(SettingsKey.fatGoal) private var fatGoal = SettingsDefault.fatGoal

    init(
        date: Date,
        calendar: Calendar,
        onAdd: @escaping (Meal) -> Void,
        onQuickAdd: @escaping (Meal) -> Void,
        onEdit: @escaping (FoodEntry) -> Void
    ) {
        self.date = date
        self.calendar = calendar
        self.onAdd = onAdd
        self.onQuickAdd = onQuickAdd
        self.onEdit = onEdit

        let start = calendar.startOfDay(for: date)
        let end = calendar.date(byAdding: .day, value: 1, to: start) ?? start.addingTimeInterval(86_400)
        _entries = Query(
            filter: #Predicate<FoodEntry> { $0.date >= start && $0.date < end },
            sort: [SortDescriptor(\FoodEntry.date), SortDescriptor(\FoodEntry.createdAt)],
            animation: .default
        )
    }

    private var totals: NutritionTotals { NutritionTotals(entries) }

    var body: some View {
        List {
            Section {
                DaySummaryHeader(
                    totals: totals,
                    calorieGoal: calorieGoal,
                    proteinGoal: proteinGoal,
                    carbGoal: carbGoal,
                    fatGoal: fatGoal
                )
                .listRowInsets(EdgeInsets(top: 12, leading: 16, bottom: 12, trailing: 16))
            }

            ForEach(Meal.allCases) { meal in
                let mealEntries = entries.filter { $0.meal == meal }
                Section {
                    ForEach(mealEntries) { entry in
                        Button { onEdit(entry) } label: { FoodEntryRow(entry: entry) }
                            .buttonStyle(.plain)
                            .swipeActions(edge: .trailing) {
                                Button(role: .destructive) { delete(entry) } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                            .swipeActions(edge: .leading) {
                                Button { toggleFavorite(entry) } label: {
                                    Label(
                                        entry.isFavorite ? "Unsave" : "Save",
                                        systemImage: entry.isFavorite ? "star.slash" : "star"
                                    )
                                }
                                .tint(.yellow)
                            }
                    }

                    HStack(spacing: 16) {
                        Button { onAdd(meal) } label: {
                            Label("Add food", systemImage: "plus.circle.fill")
                        }
                        Button { onQuickAdd(meal) } label: {
                            Label("Saved", systemImage: "bolt.circle.fill")
                        }
                    }
                    .font(.subheadline)
                    .buttonStyle(.plain)
                    .foregroundStyle(Color.accentColor)
                } header: {
                    HStack {
                        Label(meal.label, systemImage: meal.symbol)
                        Spacer()
                        Text("\(NutritionTotals(mealEntries).calories.calorieText) kcal")
                            .monospacedDigit()
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
    }

    private func delete(_ entry: FoodEntry) {
        context.delete(entry)
        try? context.save()
    }

    private func toggleFavorite(_ entry: FoodEntry) {
        entry.isFavorite.toggle()
        try? context.save()
    }
}

/// Ring + remaining calories + macro bars.
struct DaySummaryHeader: View {
    let totals: NutritionTotals
    let calorieGoal: Double
    let proteinGoal: Double
    let carbGoal: Double
    let fatGoal: Double

    private var progress: Double { calorieGoal > 0 ? totals.calories / calorieGoal : 0 }
    private var remaining: Double { calorieGoal - totals.calories }

    var body: some View {
        VStack(spacing: 16) {
            HStack(spacing: 20) {
                ZStack {
                    RingView(progress: progress)
                    VStack(spacing: 0) {
                        Text(totals.calories.calorieText)
                            .font(.title2.weight(.bold))
                            .monospacedDigit()
                        Text("kcal")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
                .frame(width: 110, height: 110)

                VStack(alignment: .leading, spacing: 6) {
                    Text(remaining >= 0 ? "\(remaining.calorieText) left" : "\(abs(remaining).calorieText) over")
                        .font(.headline)
                        .foregroundStyle(remaining >= 0 ? .primary : Color.orange)
                    Text("Goal \(calorieGoal.calorieText) kcal")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Text("\(Int((progress * 100).rounded()))% of goal")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }

                Spacer(minLength: 0)
            }

            VStack(spacing: 10) {
                MacroBar(title: "Protein", value: totals.protein, goal: proteinGoal, color: .blue)
                MacroBar(title: "Carbs", value: totals.carbs, goal: carbGoal, color: .purple)
                MacroBar(title: "Fat", value: totals.fat, goal: fatGoal, color: .pink)
            }
        }
    }
}

struct FoodEntryRow: View {
    let entry: FoodEntry

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(entry.name.isEmpty ? "Untitled" : entry.name)
                        .font(.body)
                    if entry.isFavorite {
                        Image(systemName: "star.fill").font(.caption2).foregroundStyle(.yellow)
                    }
                }
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Text("\(entry.calories.calorieText)")
                .font(.body.weight(.medium))
                .monospacedDigit()
        }
        .padding(.vertical, 2)
        .frame(minHeight: 40)
    }

    private var subtitle: String {
        var parts: [String] = []
        if entry.servings != 1 { parts.append("\(entry.servings.servingText) servings") }
        parts.append("P \(entry.protein.gramText) · C \(entry.carbs.gramText) · F \(entry.fat.gramText)")
        return parts.joined(separator: " · ")
    }
}

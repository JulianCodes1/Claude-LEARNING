import SwiftUI
import SwiftData

/// Re-log something already eaten before: starred foods first, then the most
/// recent distinct entries.
struct QuickAddView: View {
    let date: Date
    let meal: Meal

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query(sort: [SortDescriptor(\FoodEntry.date, order: .reverse)]) private var allEntries: [FoodEntry]

    @State private var searchText = ""
    @State private var selectedMeal: Meal

    init(date: Date, meal: Meal) {
        self.date = date
        self.meal = meal
        _selectedMeal = State(initialValue: meal)
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Picker("Meal", selection: $selectedMeal) {
                        ForEach(Meal.allCases) { option in
                            Text(option.label).tag(option)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                if !favorites.isEmpty {
                    Section("Saved") {
                        ForEach(favorites) { entry in
                            QuickAddRow(entry: entry) { add(entry) }
                        }
                    }
                }

                Section("Recent") {
                    if recents.isEmpty {
                        Text("Nothing logged yet.").foregroundStyle(.secondary)
                    } else {
                        ForEach(recents) { entry in
                            QuickAddRow(entry: entry) { add(entry) }
                        }
                    }
                }
            }
            .searchable(text: $searchText, prompt: "Search foods")
            .navigationTitle("Quick Add")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Done") { dismiss() } }
            }
        }
    }

    private var matching: [FoodEntry] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return allEntries }
        return allEntries.filter { $0.name.localizedCaseInsensitiveContains(query) }
    }

    private var favorites: [FoodEntry] {
        deduplicated(matching.filter(\.isFavorite))
    }

    /// Most recent entries, one row per food name, excluding anything already
    /// listed under Saved.
    private var recents: [FoodEntry] {
        let favoriteNames = Set(favorites.map { $0.name.lowercased() })
        let candidates = matching.filter { !favoriteNames.contains($0.name.lowercased()) }
        return Array(deduplicated(candidates).prefix(25))
    }

    private func deduplicated(_ entries: [FoodEntry]) -> [FoodEntry] {
        var seen = Set<String>()
        return entries.filter { seen.insert($0.name.lowercased()).inserted }
    }

    private func add(_ template: FoodEntry) {
        let calendar = Calendar.current
        let now = Date()
        let stamped = calendar.date(
            bySettingHour: calendar.component(.hour, from: now),
            minute: calendar.component(.minute, from: now),
            second: 0,
            of: date
        ) ?? date

        let entry = FoodEntry(
            name: template.name,
            caloriesPerServing: template.caloriesPerServing,
            proteinPerServing: template.proteinPerServing,
            carbsPerServing: template.carbsPerServing,
            fatPerServing: template.fatPerServing,
            servings: template.servings,
            meal: selectedMeal,
            date: stamped,
            isFavorite: template.isFavorite
        )
        context.insert(entry)
        try? context.save()
        dismiss()
    }
}

private struct QuickAddRow: View {
    let entry: FoodEntry
    let onAdd: () -> Void

    var body: some View {
        Button(action: onAdd) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(entry.name)
                    Text("\(entry.caloriesPerServing.calorieText) kcal per serving")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "plus.circle.fill").foregroundStyle(Color.accentColor)
            }
        }
        .buttonStyle(.plain)
    }
}

import SwiftUI
import SwiftData

struct FoodEntryEditorView: View {
    enum Mode {
        case create(date: Date, meal: Meal)
        case edit(FoodEntry)
    }

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    private let mode: Mode

    @State private var name: String
    @State private var meal: Meal
    @State private var date: Date
    @State private var servings: Double
    @State private var calories: Double
    @State private var protein: Double
    @State private var carbs: Double
    @State private var fat: Double
    @State private var isFavorite: Bool

    init(mode: Mode) {
        self.mode = mode
        switch mode {
        case .create(let date, let meal):
            // New entries land at "now" on the selected day, so the day's log
            // stays in the order things were eaten.
            let calendar = Calendar.current
            let now = Date()
            let stamped = calendar.date(
                bySettingHour: calendar.component(.hour, from: now),
                minute: calendar.component(.minute, from: now),
                second: 0,
                of: date
            ) ?? date
            _name = State(initialValue: "")
            _meal = State(initialValue: meal)
            _date = State(initialValue: stamped)
            _servings = State(initialValue: 1)
            _calories = State(initialValue: 0)
            _protein = State(initialValue: 0)
            _carbs = State(initialValue: 0)
            _fat = State(initialValue: 0)
            _isFavorite = State(initialValue: false)
        case .edit(let entry):
            _name = State(initialValue: entry.name)
            _meal = State(initialValue: entry.meal)
            _date = State(initialValue: entry.date)
            _servings = State(initialValue: entry.servings)
            _calories = State(initialValue: entry.caloriesPerServing)
            _protein = State(initialValue: entry.proteinPerServing)
            _carbs = State(initialValue: entry.carbsPerServing)
            _fat = State(initialValue: entry.fatPerServing)
            _isFavorite = State(initialValue: entry.isFavorite)
        }
    }

    private var isEditing: Bool {
        if case .edit = mode { return true }
        return false
    }

    /// Calories implied by the macros (4/4/9 kcal per gram) — a sanity check on
    /// hand-entered numbers.
    private var caloriesFromMacros: Double { protein * 4 + carbs * 4 + fat * 9 }

    private var macrosDisagree: Bool {
        caloriesFromMacros > 0 && abs(caloriesFromMacros - calories) > max(25, calories * 0.1)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Food name", text: $name)
                        .font(.headline)
                    Picker("Meal", selection: $meal) {
                        ForEach(Meal.allCases) { option in
                            Label(option.label, systemImage: option.symbol).tag(option)
                        }
                    }
                    DatePicker("Time", selection: $date, displayedComponents: [.date, .hourAndMinute])
                }

                Section {
                    HStack {
                        Text("Servings")
                        Spacer()
                        TextField("1", value: $servings, format: .number)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 80)
                        Stepper("", value: $servings, in: 0.25...20, step: 0.25)
                            .labelsHidden()
                    }
                } header: {
                    Text("Amount")
                } footer: {
                    Text("Nutrition below is per serving.")
                }

                Section("Per serving") {
                    NutrientField(title: "Calories", unit: "kcal", value: $calories)
                    NutrientField(title: "Protein", unit: "g", value: $protein)
                    NutrientField(title: "Carbs", unit: "g", value: $carbs)
                    NutrientField(title: "Fat", unit: "g", value: $fat)

                    if macrosDisagree {
                        Button {
                            calories = (caloriesFromMacros).rounded()
                        } label: {
                            Label(
                                "Macros add up to \(caloriesFromMacros.calorieText) kcal — use that",
                                systemImage: "wand.and.stars"
                            )
                            .font(.footnote)
                        }
                    }
                }

                Section {
                    LabeledContent("Calories") {
                        Text("\((calories * servings).calorieText) kcal").monospacedDigit()
                    }
                    LabeledContent("Protein") {
                        Text("\((protein * servings).gramText) g").monospacedDigit()
                    }
                    LabeledContent("Carbs") {
                        Text("\((carbs * servings).gramText) g").monospacedDigit()
                    }
                    LabeledContent("Fat") {
                        Text("\((fat * servings).gramText) g").monospacedDigit()
                    }
                } header: {
                    Text("Total logged")
                }

                Section {
                    Toggle(isOn: $isFavorite) {
                        Label("Save for quick add", systemImage: "star")
                    }
                }

                if isEditing {
                    Section {
                        Button("Delete Entry", role: .destructive) { deleteEntry() }
                    }
                }
            }
            .navigationTitle(isEditing ? "Edit Food" : "Log Food")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                        .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }

    private func save() {
        let entry: FoodEntry
        switch mode {
        case .create:
            entry = FoodEntry()
            context.insert(entry)
        case .edit(let existing):
            entry = existing
        }

        entry.name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        entry.meal = meal
        entry.date = date
        entry.servings = max(servings, 0)
        entry.caloriesPerServing = max(calories, 0)
        entry.proteinPerServing = max(protein, 0)
        entry.carbsPerServing = max(carbs, 0)
        entry.fatPerServing = max(fat, 0)
        entry.isFavorite = isFavorite

        try? context.save()
        dismiss()
    }

    private func deleteEntry() {
        guard case .edit(let entry) = mode else { return }
        context.delete(entry)
        try? context.save()
        dismiss()
    }
}

private struct NutrientField: View {
    let title: String
    let unit: String
    @Binding var value: Double

    var body: some View {
        HStack {
            Text(title)
            Spacer()
            TextField("0", value: $value, format: .number)
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.trailing)
                .frame(width: 90)
            Text(unit)
                .foregroundStyle(.secondary)
                .frame(width: 34, alignment: .leading)
        }
    }
}

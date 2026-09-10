import SwiftUI
import SwiftData
import UIKit

enum FoodSheet: Identifiable {
    case new(date: Date, meal: Meal)
    case edit(FoodEntry)
    case quickAdd(date: Date, meal: Meal)

    var id: String {
        switch self {
        case .new(let date, let meal): "new-\(meal.rawValue)-\(date.timeIntervalSince1970)"
        case .edit(let entry): entry.uuid.uuidString
        case .quickAdd(let date, let meal): "quick-\(meal.rawValue)-\(date.timeIntervalSince1970)"
        }
    }
}

struct CaloriesScreen: View {
    @Environment(AppState.self) private var appState
    @AppStorage(SettingsKey.firstWeekday) private var firstWeekday = Calendar.current.firstWeekday

    @State private var foodSheet: FoodSheet?

    private var calendar: Calendar { AppCalendar.make(firstWeekday: firstWeekday) }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                WeekStripView(
                    selectedDate: appState.selectedDate,
                    calendar: calendar,
                    onSelect: { withAnimation(.snappy) { appState.select($0, calendar: calendar) } },
                    onStepWeek: { step in
                        guard let moved = calendar.date(byAdding: .day, value: 7 * step, to: appState.selectedDate)
                        else { return }
                        withAnimation(.snappy) { appState.select(moved, calendar: calendar) }
                    }
                )
                .padding(.bottom, 8)
                .background(Color(uiColor: .secondarySystemBackground))

                DayCaloriesView(
                    date: appState.selectedDate,
                    calendar: calendar,
                    onAdd: { meal in foodSheet = .new(date: appState.selectedDate, meal: meal) },
                    onQuickAdd: { meal in foodSheet = .quickAdd(date: appState.selectedDate, meal: meal) },
                    onEdit: { entry in foodSheet = .edit(entry) }
                )
                .id(calendar.startOfDay(for: appState.selectedDate))
            }
            .navigationTitle("Calories")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Today") { withAnimation { appState.goToToday(calendar: calendar) } }
                        .disabled(calendar.isDateInToday(appState.selectedDate))
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        ForEach(Meal.allCases) { meal in
                            Button {
                                foodSheet = .new(date: appState.selectedDate, meal: meal)
                            } label: {
                                Label("Add to \(meal.label)", systemImage: meal.symbol)
                            }
                        }
                        Divider()
                        Button {
                            foodSheet = .quickAdd(
                                date: appState.selectedDate,
                                meal: Meal.suggested(for: Date(), calendar: calendar)
                            )
                        } label: {
                            Label("Quick Add from Saved", systemImage: "bolt.fill")
                        }
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("Log food")
                }
            }
            .sheet(item: $foodSheet) { sheet in
                switch sheet {
                case .new(let date, let meal):
                    FoodEntryEditorView(mode: .create(date: date, meal: meal))
                case .edit(let entry):
                    FoodEntryEditorView(mode: .edit(entry))
                case .quickAdd(let date, let meal):
                    QuickAddView(date: date, meal: meal)
                }
            }
        }
    }
}

/// One week of tappable day chips with arrows to move week by week.
struct WeekStripView: View {
    let selectedDate: Date
    let calendar: Calendar
    let onSelect: (Date) -> Void
    let onStepWeek: (Int) -> Void

    var body: some View {
        VStack(spacing: 6) {
            HStack {
                Button { onStepWeek(-1) } label: { Image(systemName: "chevron.left") }
                    .accessibilityLabel("Previous week")
                Spacer()
                Text(selectedDate.formatted(.dateTime.weekday(.wide).month(.wide).day()))
                    .font(.subheadline.weight(.semibold))
                Spacer()
                Button { onStepWeek(1) } label: { Image(systemName: "chevron.right") }
                    .accessibilityLabel("Next week")
            }
            .padding(.horizontal)
            .padding(.top, 8)

            HStack(spacing: 6) {
                ForEach(calendar.weekDays(containing: selectedDate), id: \.self) { day in
                    let isSelected = calendar.isSameDay(day, selectedDate)
                    VStack(spacing: 4) {
                        Text(day.formatted(.dateTime.weekday(.narrow)))
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                        Text(day.formatted(.dateTime.day()))
                            .font(.subheadline.weight(isSelected ? .bold : .regular))
                            .foregroundStyle(isSelected ? Color(uiColor: .systemBackground) : .primary)
                            .frame(width: 32, height: 32)
                            .background {
                                if isSelected {
                                    Circle().fill(Color.primary)
                                } else if calendar.isDateInToday(day) {
                                    Circle().stroke(Color.accentColor, lineWidth: 1.5)
                                }
                            }
                    }
                    .frame(maxWidth: .infinity)
                    .contentShape(Rectangle())
                    .onTapGesture { onSelect(day) }
                    .accessibilityLabel(day.formatted(.dateTime.weekday(.wide).month().day()))
                    .accessibilityAddTraits(isSelected ? .isSelected : [])
                }
            }
            .padding(.horizontal, 8)
        }
    }
}

import SwiftUI
import SwiftData

/// Sheet routing for the event editor.
enum EventSheet: Identifiable {
    case new(Date)
    case edit(CalendarEvent)

    var id: String {
        switch self {
        case .new(let date): "new-\(date.timeIntervalSince1970)"
        case .edit(let event): event.uuid.uuidString
        }
    }
}

struct CalendarScreen: View {
    @Environment(AppState.self) private var appState
    @Environment(\.modelContext) private var context

    @Query(sort: \CalendarEvent.startDate) private var events: [CalendarEvent]
    @Query private var foodEntries: [FoodEntry]

    @AppStorage(SettingsKey.firstWeekday) private var firstWeekday = Calendar.current.firstWeekday
    @AppStorage(SettingsKey.dailyCalorieGoal) private var calorieGoal = SettingsDefault.dailyCalorieGoal

    @State private var eventSheet: EventSheet?
    @State private var detailOccurrence: EventOccurrence?
    @State private var searchText = ""

    private var calendar: Calendar { AppCalendar.make(firstWeekday: firstWeekday) }

    var body: some View {
        NavigationStack {
            Group {
                if searchText.isEmpty {
                    calendarBody
                } else {
                    EventSearchResults(
                        occurrences: searchResults,
                        calendar: calendar,
                        onSelect: { detailOccurrence = $0 }
                    )
                }
            }
            .navigationTitle(monthTitle)
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $searchText, placement: .navigationBarDrawer(displayMode: .automatic), prompt: "Search events")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Today") { withAnimation { appState.goToToday(calendar: calendar) } }
                        .disabled(calendar.isDateInToday(appState.selectedDate) && isViewingCurrentMonth)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        eventSheet = .new(defaultStartDate)
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("New Event")
                }
            }
            .navigationDestination(item: $detailOccurrence) { occurrence in
                EventDetailView(occurrence: occurrence) { event in
                    eventSheet = .edit(event)
                }
            }
            .sheet(item: $eventSheet) { sheet in
                switch sheet {
                case .new(let date):
                    EventEditorView(mode: .create(startDate: date))
                case .edit(let event):
                    EventEditorView(mode: .edit(event))
                }
            }
        }
    }

    // MARK: - Calendar body

    private var calendarBody: some View {
        VStack(spacing: 0) {
            MonthHeaderView(
                month: appState.visibleMonth,
                onPrevious: { step(by: -1) },
                onNext: { step(by: 1) }
            )

            MonthGridView(
                month: appState.visibleMonth,
                selectedDate: appState.selectedDate,
                calendar: calendar,
                dayColors: dayColors,
                calorieProgress: calorieProgress,
                onSelect: { date in
                    withAnimation(.snappy) { appState.select(date, calendar: calendar) }
                }
            )
            .padding(.horizontal, 8)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 30)
                    .onEnded { value in
                        if value.translation.width < -40 { step(by: 1) }
                        if value.translation.width > 40 { step(by: -1) }
                    }
            )

            Divider().padding(.top, 8)

            DayAgendaView(
                date: appState.selectedDate,
                occurrences: selectedDayOccurrences,
                calendar: calendar,
                calorieSummary: selectedDayCalorieSummary,
                calorieGoal: calorieGoal,
                onSelect: { detailOccurrence = $0 },
                onDelete: delete(_:),
                onAdd: { eventSheet = .new(defaultStartDate) }
            )
        }
    }

    // MARK: - Derived data

    private var isViewingCurrentMonth: Bool {
        calendar.isDate(appState.visibleMonth, equalTo: Date(), toGranularity: .month)
    }

    private var monthTitle: String {
        DateFormatter.monthAndYear.string(from: appState.visibleMonth)
    }

    private var visibleDays: [Date] {
        calendar.monthGridDays(for: appState.visibleMonth)
    }

    private var visibleInterval: DateInterval? {
        guard let first = visibleDays.first, let last = visibleDays.last else { return nil }
        return DateInterval(start: calendar.startOfDay(for: first), end: calendar.endOfDay(for: last))
    }

    /// Occurrences in the visible grid, grouped by day, so the month cells can
    /// draw their dots without re-expanding recurrences per cell.
    private var occurrencesByDay: [Date: [EventOccurrence]] {
        guard let interval = visibleInterval else { return [:] }
        let occurrences = RecurrenceEngine.occurrences(for: visibleEvents, in: interval, calendar: calendar)
        return Dictionary(grouping: occurrences) { calendar.startOfDay(for: $0.start) }
    }

    private var visibleEvents: [CalendarEvent] {
        events.filter { $0.category?.isVisible ?? true }
    }

    private var dayColors: [Date: [Color]] {
        occurrencesByDay.mapValues { occurrences in
            occurrences.prefix(4).map { Color(hex: $0.event.category?.colorHex ?? "8E8E93") }
        }
    }

    private var calorieProgress: [Date: Double] {
        guard calorieGoal > 0 else { return [:] }
        let grouped = Dictionary(grouping: foodEntries) { calendar.startOfDay(for: $0.date) }
        return grouped.mapValues { entries in
            min(1.5, entries.reduce(0) { $0 + $1.calories } / calorieGoal)
        }
    }

    private var selectedDayOccurrences: [EventOccurrence] {
        let day = calendar.startOfDay(for: appState.selectedDate)
        if let cached = occurrencesByDay[day] { return sorted(cached) }
        let interval = DateInterval(start: day, end: calendar.endOfDay(for: day))
        return sorted(RecurrenceEngine.occurrences(for: visibleEvents, in: interval, calendar: calendar))
    }

    private func sorted(_ occurrences: [EventOccurrence]) -> [EventOccurrence] {
        occurrences.sorted { lhs, rhs in
            if lhs.event.isAllDay != rhs.event.isAllDay { return lhs.event.isAllDay }
            return lhs.start < rhs.start
        }
    }

    private var selectedDayCalorieSummary: NutritionTotals {
        let day = calendar.startOfDay(for: appState.selectedDate)
        return NutritionTotals(foodEntries.filter { calendar.isSameDay($0.date, day) })
    }

    private var searchResults: [EventOccurrence] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return [] }

        let matches = events.filter { event in
            event.title.localizedCaseInsensitiveContains(query)
                || event.notes.localizedCaseInsensitiveContains(query)
                || event.location.localizedCaseInsensitiveContains(query)
                || (event.category?.name.localizedCaseInsensitiveContains(query) ?? false)
        }

        // Show a year around today so repeating matches surface sensibly.
        let start = calendar.date(byAdding: .month, value: -6, to: Date()) ?? Date()
        let end = calendar.date(byAdding: .month, value: 12, to: Date()) ?? Date()
        return RecurrenceEngine.occurrences(for: matches, in: DateInterval(start: start, end: end), calendar: calendar)
    }

    /// New events start on the selected day, at the next whole hour if that day
    /// is today, otherwise at 9am.
    private var defaultStartDate: Date {
        let day = calendar.startOfDay(for: appState.selectedDate)
        if calendar.isDateInToday(day) {
            let hour = calendar.component(.hour, from: Date())
            return calendar.date(bySettingHour: min(hour + 1, 23), minute: 0, second: 0, of: day) ?? day
        }
        return calendar.date(bySettingHour: 9, minute: 0, second: 0, of: day) ?? day
    }

    // MARK: - Actions

    private func step(by months: Int) {
        guard let next = calendar.date(byAdding: .month, value: months, to: appState.visibleMonth) else { return }
        withAnimation(.snappy) {
            appState.visibleMonth = calendar.startOfMonth(for: next)
            // Keep the selection inside the month the user is looking at,
            // clamping the day so 31 January -> 28 February works.
            let day = calendar.component(.day, from: appState.selectedDate)
            let lastDay = calendar.range(of: .day, in: .month, for: appState.visibleMonth)?.count ?? 28
            var components = calendar.dateComponents([.year, .month], from: appState.visibleMonth)
            components.day = min(day, lastDay)
            appState.selectedDate = calendar.date(from: components).map { calendar.startOfDay(for: $0) }
                ?? appState.visibleMonth
        }
    }

    private func delete(_ occurrence: EventOccurrence) {
        let event = occurrence.event
        NotificationManager.shared.cancel(for: event)
        context.delete(event)
        try? context.save()
    }
}

// MARK: - Month header

struct MonthHeaderView: View {
    let month: Date
    let onPrevious: () -> Void
    let onNext: () -> Void

    var body: some View {
        HStack {
            Text(DateFormatter.monthAndYear.string(from: month))
                .font(.title2.weight(.semibold))
                .contentTransition(.numericText())

            Spacer()

            Button(action: onPrevious) { Image(systemName: "chevron.left") }
                .accessibilityLabel("Previous month")
            Button(action: onNext) { Image(systemName: "chevron.right") }
                .accessibilityLabel("Next month")
                .padding(.leading, 12)
        }
        .font(.headline)
        .padding(.horizontal)
        .padding(.top, 4)
        .padding(.bottom, 8)
    }
}

#Preview {
    RootView()
        .environment(AppState())
        .modelContainer(for: [CalendarEvent.self, EventCategory.self, FoodEntry.self], inMemory: true)
}

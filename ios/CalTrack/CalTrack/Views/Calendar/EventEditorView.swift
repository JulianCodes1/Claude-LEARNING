import SwiftUI
import SwiftData

struct EventEditorView: View {
    enum Mode {
        case create(startDate: Date)
        case edit(CalendarEvent)
    }

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \EventCategory.sortIndex) private var categories: [EventCategory]
    @AppStorage(SettingsKey.defaultAlert) private var defaultAlert = EventAlert.none.rawValue

    private let mode: Mode

    @State private var title: String
    @State private var location: String
    @State private var notes: String
    @State private var isAllDay: Bool
    @State private var startDate: Date
    @State private var endDate: Date
    @State private var recurrence: Recurrence
    @State private var hasRecurrenceEnd: Bool
    @State private var recurrenceEndDate: Date
    @State private var alert: EventAlert
    @State private var selectedCategoryID: UUID?
    @State private var isConfirmingDelete = false

    init(mode: Mode) {
        self.mode = mode
        switch mode {
        case .create(let start):
            _title = State(initialValue: "")
            _location = State(initialValue: "")
            _notes = State(initialValue: "")
            _isAllDay = State(initialValue: false)
            _startDate = State(initialValue: start)
            _endDate = State(initialValue: start.addingTimeInterval(3600))
            _recurrence = State(initialValue: .none)
            _hasRecurrenceEnd = State(initialValue: false)
            _recurrenceEndDate = State(initialValue: start.addingTimeInterval(60 * 60 * 24 * 30))
            _alert = State(initialValue: .none)
            _selectedCategoryID = State(initialValue: nil)
        case .edit(let event):
            _title = State(initialValue: event.title)
            _location = State(initialValue: event.location)
            _notes = State(initialValue: event.notes)
            _isAllDay = State(initialValue: event.isAllDay)
            _startDate = State(initialValue: event.startDate)
            _endDate = State(initialValue: event.endDate)
            _recurrence = State(initialValue: event.recurrence)
            _hasRecurrenceEnd = State(initialValue: event.recurrenceEndDate != nil)
            _recurrenceEndDate = State(initialValue: event.recurrenceEndDate
                                       ?? event.startDate.addingTimeInterval(60 * 60 * 24 * 30))
            _alert = State(initialValue: event.alert)
            _selectedCategoryID = State(initialValue: event.category?.uuid)
        }
    }

    private var isEditing: Bool {
        if case .edit = mode { return true }
        return false
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Title", text: $title)
                        .font(.headline)
                    TextField("Location", text: $location)
                }

                Section {
                    Toggle("All-day", isOn: $isAllDay.animation())

                    DatePicker(
                        "Starts",
                        selection: $startDate,
                        displayedComponents: isAllDay ? [.date] : [.date, .hourAndMinute]
                    )
                    DatePicker(
                        "Ends",
                        selection: $endDate,
                        in: startDate...,
                        displayedComponents: isAllDay ? [.date] : [.date, .hourAndMinute]
                    )
                }

                Section {
                    Picker("Repeat", selection: $recurrence) {
                        ForEach(Recurrence.allCases) { option in
                            Text(option.label).tag(option)
                        }
                    }
                    if recurrence != .none {
                        Toggle("End repeat", isOn: $hasRecurrenceEnd.animation())
                        if hasRecurrenceEnd {
                            DatePicker(
                                "End date",
                                selection: $recurrenceEndDate,
                                in: startDate...,
                                displayedComponents: [.date]
                            )
                        }
                    }
                }

                Section {
                    Picker("Alert", selection: $alert) {
                        ForEach(EventAlert.allCases) { option in
                            Text(option.label).tag(option)
                        }
                    }
                }

                Section("Calendar") {
                    Picker("Calendar", selection: $selectedCategoryID) {
                        Text("None").tag(UUID?.none)
                        ForEach(categories) { category in
                            Label {
                                Text(category.name)
                            } icon: {
                                Image(systemName: "circle.fill").foregroundStyle(Color(hex: category.colorHex))
                            }
                            .tag(UUID?.some(category.uuid))
                        }
                    }
                    .pickerStyle(.inline)
                    .labelsHidden()
                }

                Section("Notes") {
                    TextField("Notes", text: $notes, axis: .vertical)
                        .lineLimit(3...8)
                }

                if isEditing {
                    Section {
                        Button("Delete Event", role: .destructive) { isConfirmingDelete = true }
                    }
                }
            }
            .navigationTitle(isEditing ? "Edit Event" : "New Event")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                        .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .onAppear {
                if case .create = mode, let stored = EventAlert(rawValue: defaultAlert) {
                    alert = stored
                }
            }
            .onChange(of: startDate) { oldValue, newValue in
                // Dragging the start time carries the end time with it.
                let duration = max(endDate.timeIntervalSince(oldValue), 0)
                endDate = newValue.addingTimeInterval(duration == 0 ? 3600 : duration)
            }
            .onChange(of: isAllDay) { _, newValue in
                guard newValue else { return }
                let calendar = Calendar.current
                startDate = calendar.startOfDay(for: startDate)
                endDate = calendar.endOfDay(for: max(endDate, startDate))
            }
            .confirmationDialog("Delete this event?", isPresented: $isConfirmingDelete, titleVisibility: .visible) {
                Button("Delete", role: .destructive) { deleteEvent() }
                Button("Cancel", role: .cancel) {}
            }
        }
    }

    // MARK: - Persistence

    private func save() {
        let category = categories.first { $0.uuid == selectedCategoryID }
        let event: CalendarEvent

        switch mode {
        case .create:
            event = CalendarEvent()
            context.insert(event)
        case .edit(let existing):
            event = existing
        }

        event.title = title.trimmingCharacters(in: .whitespacesAndNewlines)
        event.location = location.trimmingCharacters(in: .whitespacesAndNewlines)
        event.notes = notes
        event.isAllDay = isAllDay
        event.startDate = startDate
        event.endDate = max(endDate, startDate)
        event.recurrence = recurrence
        event.recurrenceEndDate = (recurrence != .none && hasRecurrenceEnd) ? recurrenceEndDate : nil
        event.alert = alert
        event.category = category

        try? context.save()

        Task { await NotificationManager.shared.reschedule(for: event) }
        dismiss()
    }

    private func deleteEvent() {
        guard case .edit(let event) = mode else { return }
        NotificationManager.shared.cancel(for: event)
        context.delete(event)
        try? context.save()
        dismiss()
    }
}

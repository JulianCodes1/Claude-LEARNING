import SwiftUI
import SwiftData

struct EventDetailView: View {
    let occurrence: EventOccurrence
    let onEdit: (CalendarEvent) -> Void

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var isConfirmingDelete = false

    private var event: CalendarEvent { occurrence.event }

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 6) {
                    Text(event.title.isEmpty ? "Untitled Event" : event.title)
                        .font(.title2.weight(.semibold))
                    if let category = event.category {
                        Label(category.name, systemImage: "circle.fill")
                            .font(.subheadline)
                            .foregroundStyle(Color(hex: category.colorHex))
                    }
                }
                .padding(.vertical, 4)
            }

            Section("When") {
                LabeledContent("Starts", value: dateText(occurrence.start))
                LabeledContent("Ends", value: dateText(occurrence.end))
                if event.isRepeating {
                    LabeledContent("Repeats", value: event.recurrence.label)
                    if let end = event.recurrenceEndDate {
                        LabeledContent("Until", value: end.formatted(date: .abbreviated, time: .omitted))
                    }
                }
                LabeledContent("Alert", value: event.alert.label)
            }

            if !event.location.isEmpty || !event.notes.isEmpty {
                Section("Details") {
                    if !event.location.isEmpty {
                        LabeledContent("Location", value: event.location)
                    }
                    if !event.notes.isEmpty {
                        Text(event.notes).font(.body)
                    }
                }
            }

            Section {
                Button("Delete Event", role: .destructive) { isConfirmingDelete = true }
            }
        }
        .navigationTitle("Event")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Edit") { onEdit(event) }
            }
        }
        .confirmationDialog(
            event.isRepeating ? "Delete this repeating event and all its occurrences?" : "Delete this event?",
            isPresented: $isConfirmingDelete,
            titleVisibility: .visible
        ) {
            Button("Delete", role: .destructive) {
                NotificationManager.shared.cancel(for: event)
                context.delete(event)
                try? context.save()
                dismiss()
            }
            Button("Cancel", role: .cancel) {}
        }
    }

    private func dateText(_ date: Date) -> String {
        event.isAllDay
            ? date.formatted(date: .complete, time: .omitted)
            : date.formatted(date: .abbreviated, time: .shortened)
    }
}

/// Flat list of search hits across every event, newest first within the window.
struct EventSearchResults: View {
    let occurrences: [EventOccurrence]
    let calendar: Calendar
    let onSelect: (EventOccurrence) -> Void

    var body: some View {
        Group {
            if occurrences.isEmpty {
                ContentUnavailableView.search
            } else {
                List(occurrences) { occurrence in
                    Button { onSelect(occurrence) } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            EventRow(occurrence: occurrence, calendar: calendar)
                            Text(occurrence.start.formatted(.dateTime.weekday().month().day().year()))
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .buttonStyle(.plain)
                }
                .listStyle(.plain)
            }
        }
    }
}

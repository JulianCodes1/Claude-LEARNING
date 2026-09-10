import SwiftUI

/// The list below the month grid: everything happening on the selected day plus
/// that day's calorie total.
struct DayAgendaView: View {
    let date: Date
    let occurrences: [EventOccurrence]
    let calendar: Calendar
    let calorieSummary: NutritionTotals
    let calorieGoal: Double
    let onSelect: (EventOccurrence) -> Void
    let onDelete: (EventOccurrence) -> Void
    let onAdd: () -> Void

    var body: some View {
        List {
            Section {
                if occurrences.isEmpty {
                    ContentUnavailableView {
                        Label("Nothing planned", systemImage: "calendar.badge.plus")
                    } description: {
                        Text("Tap + to add an event to this day.")
                    } actions: {
                        Button("New Event", action: onAdd)
                    }
                    .listRowBackground(Color.clear)
                } else {
                    ForEach(occurrences) { occurrence in
                        Button { onSelect(occurrence) } label: {
                            EventRow(occurrence: occurrence, calendar: calendar)
                        }
                        .buttonStyle(.plain)
                        .swipeActions(edge: .trailing) {
                            Button(role: .destructive) { onDelete(occurrence) } label: {
                                Label("Delete", systemImage: "trash")
                            }
                        }
                    }
                }
            } header: {
                Text(date.formatted(.dateTime.weekday(.wide).month(.wide).day()))
            }

            Section {
                CalorieSummaryRow(totals: calorieSummary, goal: calorieGoal)
            }
        }
        .listStyle(.insetGrouped)
    }
}

struct EventRow: View {
    let occurrence: EventOccurrence
    let calendar: Calendar

    var body: some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 2)
                .fill(Color(hex: occurrence.event.category?.colorHex ?? "8E8E93"))
                .frame(width: 4)
                .frame(maxHeight: .infinity)

            VStack(alignment: .leading, spacing: 3) {
                Text(occurrence.event.title.isEmpty ? "Untitled Event" : occurrence.event.title)
                    .font(.body.weight(.medium))

                HStack(spacing: 6) {
                    Text(occurrence.timeText(calendar: calendar))
                    if !occurrence.event.location.isEmpty {
                        Text("·")
                        Label(occurrence.event.location, systemImage: "mappin.and.ellipse")
                            .labelStyle(.titleAndIcon)
                            .lineLimit(1)
                    }
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }

            Spacer(minLength: 0)

            VStack(alignment: .trailing, spacing: 4) {
                if occurrence.event.isRepeating {
                    Image(systemName: "repeat").font(.caption2).foregroundStyle(.secondary)
                }
                if occurrence.event.alert != .none {
                    Image(systemName: "bell.fill").font(.caption2).foregroundStyle(.secondary)
                }
            }
        }
        .padding(.vertical, 4)
        .frame(minHeight: 44)
    }
}

/// Compact bridge to the Calories tab, shown at the bottom of each day.
struct CalorieSummaryRow: View {
    let totals: NutritionTotals
    let goal: Double

    private var progress: Double { goal > 0 ? totals.calories / goal : 0 }

    var body: some View {
        HStack(spacing: 14) {
            RingView(progress: progress, lineWidth: 6)
                .frame(width: 38, height: 38)

            VStack(alignment: .leading, spacing: 2) {
                Text("\(totals.calories.calorieText) / \(goal.calorieText) kcal")
                    .font(.subheadline.weight(.medium))
                Text(totals.isEmpty
                     ? "No food logged yet"
                     : "P \(totals.protein.gramText)g · C \(totals.carbs.gramText)g · F \(totals.fat.gramText)g")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Image(systemName: "flame.fill")
                .foregroundStyle(progress > 1 ? .orange : .green)
        }
        .padding(.vertical, 2)
    }
}

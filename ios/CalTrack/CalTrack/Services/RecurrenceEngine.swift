import Foundation

/// Expands stored events (which may repeat) into the concrete occurrences that
/// fall inside a date range. Keeping this free of SwiftUI and SwiftData makes it
/// easy to reason about — and to unit test.
enum RecurrenceEngine {

    /// Hard ceiling on generated occurrences per event, so a daily event with no
    /// end date can never spin forever.
    private static let iterationLimit = 5_000

    static func occurrences(
        for events: [CalendarEvent],
        in range: DateInterval,
        calendar: Calendar = .current
    ) -> [EventOccurrence] {
        events
            .flatMap { occurrences(for: $0, in: range, calendar: calendar) }
            .sorted { lhs, rhs in
                if lhs.start != rhs.start { return lhs.start < rhs.start }
                return lhs.event.title.localizedCaseInsensitiveCompare(rhs.event.title) == .orderedAscending
            }
    }

    static func occurrences(
        for event: CalendarEvent,
        in range: DateInterval,
        calendar: Calendar = .current
    ) -> [EventOccurrence] {
        let duration = event.duration

        guard let step = event.recurrence.step else {
            let occurrence = EventOccurrence(event: event, start: event.startDate, end: event.endDate)
            return overlaps(occurrence, range, calendar: calendar) ? [occurrence] : []
        }

        var results: [EventOccurrence] = []
        var start = event.startDate
        var iterations = 0

        while iterations < iterationLimit {
            iterations += 1

            if start > range.end { break }
            if let limit = event.recurrenceEndDate, start > calendar.endOfDay(for: limit) { break }

            let occurrence = EventOccurrence(event: event, start: start, end: start.addingTimeInterval(duration))
            let isWeekend = calendar.isDateInWeekend(start)
            if !(event.recurrence == .weekdays && isWeekend), overlaps(occurrence, range, calendar: calendar) {
                results.append(occurrence)
            }

            guard let next = calendar.date(byAdding: step, to: start), next > start else { break }
            start = next
        }

        return results
    }

    /// The next occurrences of an event from `date` onward — used for scheduling
    /// a rolling window of notifications.
    static func upcomingOccurrences(
        for event: CalendarEvent,
        from date: Date = Date(),
        limit: Int,
        calendar: Calendar = .current
    ) -> [EventOccurrence] {
        // Look a couple of years ahead; enough for any realistic reminder window.
        guard let horizon = calendar.date(byAdding: .year, value: 2, to: date) else { return [] }
        let range = DateInterval(start: date, end: horizon)
        return Array(occurrences(for: event, in: range, calendar: calendar).prefix(limit))
    }

    private static func overlaps(_ occurrence: EventOccurrence, _ range: DateInterval, calendar: Calendar) -> Bool {
        // An all-day event covers its whole day even when its end time is midnight.
        let end = occurrence.event.isAllDay ? calendar.endOfDay(for: occurrence.end) : occurrence.end
        return occurrence.start <= range.end && max(end, occurrence.start) >= range.start
    }
}

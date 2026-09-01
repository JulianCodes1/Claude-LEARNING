import Foundation
import SwiftData

/// How often an event repeats. Stored on the event as its raw value.
enum Recurrence: String, Codable, CaseIterable, Identifiable {
    case none
    case daily
    case weekdays
    case weekly
    case biweekly
    case monthly
    case yearly

    var id: String { rawValue }

    var label: String {
        switch self {
        case .none: "Never"
        case .daily: "Every Day"
        case .weekdays: "Every Weekday"
        case .weekly: "Every Week"
        case .biweekly: "Every 2 Weeks"
        case .monthly: "Every Month"
        case .yearly: "Every Year"
        }
    }

    /// The step between occurrences, or `nil` for events that never repeat.
    var step: DateComponents? {
        switch self {
        case .none: nil
        case .daily, .weekdays: DateComponents(day: 1)
        case .weekly: DateComponents(day: 7)
        case .biweekly: DateComponents(day: 14)
        case .monthly: DateComponents(month: 1)
        case .yearly: DateComponents(year: 1)
        }
    }
}

/// How long before an event the local notification fires.
enum EventAlert: Int, Codable, CaseIterable, Identifiable {
    case none = -1
    case atTime = 0
    case fiveMinutes = 5
    case fifteenMinutes = 15
    case thirtyMinutes = 30
    case oneHour = 60
    case oneDay = 1440

    var id: Int { rawValue }

    var label: String {
        switch self {
        case .none: "None"
        case .atTime: "At time of event"
        case .fiveMinutes: "5 minutes before"
        case .fifteenMinutes: "15 minutes before"
        case .thirtyMinutes: "30 minutes before"
        case .oneHour: "1 hour before"
        case .oneDay: "1 day before"
        }
    }
}

@Model
final class CalendarEvent {
    /// Stable identifier used for notification requests and occurrence ids.
    /// (`PersistentModel` supplies its own `id`, so this one is named `uuid`.)
    var uuid: UUID = UUID()
    var title: String = ""
    var notes: String = ""
    var location: String = ""
    var startDate: Date = Date()
    var endDate: Date = Date()
    var isAllDay: Bool = false
    var recurrence: Recurrence = Recurrence.none
    /// Last day a repeating event may occur on. `nil` means it repeats forever.
    var recurrenceEndDate: Date?
    var alert: EventAlert = EventAlert.none
    var createdAt: Date = Date()
    var category: EventCategory?

    init(
        title: String = "",
        notes: String = "",
        location: String = "",
        startDate: Date = Date(),
        endDate: Date = Date().addingTimeInterval(3600),
        isAllDay: Bool = false,
        recurrence: Recurrence = .none,
        recurrenceEndDate: Date? = nil,
        alert: EventAlert = .none,
        category: EventCategory? = nil
    ) {
        self.uuid = UUID()
        self.title = title
        self.notes = notes
        self.location = location
        self.startDate = startDate
        self.endDate = endDate
        self.isAllDay = isAllDay
        self.recurrence = recurrence
        self.recurrenceEndDate = recurrenceEndDate
        self.alert = alert
        self.createdAt = Date()
        self.category = category
    }

    var duration: TimeInterval { max(0, endDate.timeIntervalSince(startDate)) }

    var isRepeating: Bool { recurrence != .none }
}

/// One concrete appearance of an event on the calendar. A non-repeating event has
/// exactly one occurrence; a repeating event has one per generated date.
struct EventOccurrence: Identifiable, Hashable {
    let event: CalendarEvent
    let start: Date
    let end: Date

    var id: String { "\(event.uuid.uuidString)-\(start.timeIntervalSince1970)" }

    static func == (lhs: EventOccurrence, rhs: EventOccurrence) -> Bool { lhs.id == rhs.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
}

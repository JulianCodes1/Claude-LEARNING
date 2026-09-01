import Foundation
import UserNotifications

/// Thin wrapper over `UNUserNotificationCenter` for event reminders.
///
/// Repeating events are handled by scheduling a rolling window of the next few
/// occurrences rather than a single repeating trigger, so that "every weekday"
/// and custom end dates stay accurate.
@MainActor
@Observable
final class NotificationManager {
    static let shared = NotificationManager()

    /// How many future occurrences of a repeating event get a reminder.
    private let scheduledOccurrenceWindow = 16

    private(set) var authorizationStatus: UNAuthorizationStatus = .notDetermined

    private let center = UNUserNotificationCenter.current()

    private init() {}

    func refreshAuthorizationStatus() async {
        authorizationStatus = await center.notificationSettings().authorizationStatus
    }

    @discardableResult
    func requestAuthorization() async -> Bool {
        let granted = (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
        await refreshAuthorizationStatus()
        return granted
    }

    /// Replaces every pending reminder for `event` with a freshly computed set.
    func reschedule(for event: CalendarEvent, calendar: Calendar = .current) async {
        cancel(for: event)

        guard event.alert != .none else { return }
        if authorizationStatus == .notDetermined {
            guard await requestAuthorization() else { return }
        }
        guard authorizationStatus == .authorized || authorizationStatus == .provisional else { return }

        let occurrences = RecurrenceEngine.upcomingOccurrences(
            for: event,
            limit: event.isRepeating ? scheduledOccurrenceWindow : 1,
            calendar: calendar
        )

        for occurrence in occurrences {
            let fireDate = occurrence.start.addingTimeInterval(TimeInterval(-event.alert.rawValue * 60))
            guard fireDate > Date() else { continue }

            let content = UNMutableNotificationContent()
            content.title = event.title.isEmpty ? "Event" : event.title
            content.body = reminderBody(for: occurrence, calendar: calendar)
            content.sound = .default

            let components = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: fireDate)
            let request = UNNotificationRequest(
                identifier: identifier(for: event, at: occurrence.start),
                content: content,
                trigger: UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
            )
            try? await center.add(request)
        }
    }

    func cancel(for event: CalendarEvent) {
        let prefix = event.uuid.uuidString
        center.getPendingNotificationRequests { requests in
            let ids = requests.map(\.identifier).filter { $0.hasPrefix(prefix) }
            guard !ids.isEmpty else { return }
            UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ids)
        }
    }

    private func identifier(for event: CalendarEvent, at start: Date) -> String {
        "\(event.uuid.uuidString)-\(Int(start.timeIntervalSince1970))"
    }

    private func reminderBody(for occurrence: EventOccurrence, calendar: Calendar) -> String {
        var parts: [String] = []
        if occurrence.event.isAllDay {
            parts.append(occurrence.start.formatted(.dateTime.weekday(.wide).month().day()))
        } else {
            parts.append(occurrence.start.formatted(date: .omitted, time: .shortened))
        }
        if !occurrence.event.location.isEmpty { parts.append(occurrence.event.location) }
        return parts.joined(separator: " · ")
    }
}

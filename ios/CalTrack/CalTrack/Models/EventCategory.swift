import Foundation
import SwiftData

/// A named, colored bucket for events — the equivalent of a "calendar" in
/// Apple's Calendar app.
@Model
final class EventCategory {
    var uuid: UUID = UUID()
    var name: String = ""
    /// Six-digit RGB hex, e.g. "FF5A5F".
    var colorHex: String = "007AFF"
    /// Hidden categories stay in the database but drop out of the calendar views.
    var isVisible: Bool = true
    var sortIndex: Int = 0

    @Relationship(deleteRule: .nullify, inverse: \CalendarEvent.category)
    var events: [CalendarEvent] = []

    init(name: String, colorHex: String, sortIndex: Int = 0, isVisible: Bool = true) {
        self.uuid = UUID()
        self.name = name
        self.colorHex = colorHex
        self.sortIndex = sortIndex
        self.isVisible = isVisible
    }

    static let defaults: [(name: String, colorHex: String)] = [
        ("Personal", "FF5A5F"),
        ("Work", "0A84FF"),
        ("Health", "30D158"),
        ("Social", "BF5AF2"),
    ]
}

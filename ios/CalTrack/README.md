# CalTrack

A simple iOS calendar app with a built-in calorie tracker. SwiftUI + SwiftData,
no third-party dependencies.

## Requirements

- Xcode 16 or newer
- iOS 17.0+ (simulator or device)

## Running it

```bash
open ios/CalTrack/CalTrack.xcodeproj
```

Pick an iPhone simulator and hit ⌘R. The first launch seeds a few sample
events and meals so the views aren't empty; erase them any time from
**Settings → Erase all data**.

The project uses Xcode 16 file-system-synchronized groups, so files added under
`CalTrack/` are picked up automatically — no target membership to manage.

## Features

### Calendar

- Month grid with today/selection highlighting, swipe or tap the chevrons to
  change month, and a **Today** button
- Colored dots per day for the events on it, and a hairline under each day
  showing how much of that day's calorie goal was logged
- Day agenda under the grid: tap an event for detail, swipe to delete
- Create/edit events with title, location, notes, all-day toggle, start/end,
  and a color-coded calendar (category)
- Repeats: daily, weekdays, weekly, every 2 weeks, monthly, yearly, with an
  optional end date
- Alerts: at time, 5/15/30 min, 1 hour or 1 day before, delivered as local
  notifications
- Search across titles, notes, locations, and calendar names
- Manage calendars (name, color, show/hide) in Settings

### Calories

- Week strip that stays in sync with the date selected on the calendar tab
- Daily ring: consumed, remaining/over, percentage of goal
- Macro bars for protein, carbs and fat against their own goals
- Four meal sections (breakfast, lunch, dinner, snacks) with per-meal totals
- Log food with per-serving nutrition and a servings multiplier; the editor
  flags when the macros don't add up to the calories you typed and offers the
  computed value
- Star foods to save them, then **Quick Add** re-logs saved or recent foods in
  one tap
- Swipe to delete an entry, or swipe the other way to save/unsave it

### Insights

- Calories-per-day bar chart over 7/30/90 days with a dashed goal line
  (Swift Charts)
- Daily average, days logged, days at or under goal, current streak, and the
  number of scheduled events in the range
- Donut of where the calories came from (protein/carbs/fat), with grams and
  percentages

### Settings

- Calorie and macro goals, plus a one-tap 30/40/30 macro split
- First day of week, default event alert
- Notification permission status and request
- Erase all data

## Project layout

```
CalTrack/
├── CalTrackApp.swift            App entry, ModelContainer, tab bar
├── Models/
│   ├── CalendarEvent.swift      Event + Recurrence/EventAlert + EventOccurrence
│   ├── EventCategory.swift      Colored "calendars"
│   └── FoodEntry.swift          Food log entry, Meal, NutritionTotals
├── Services/
│   ├── RecurrenceEngine.swift   Expands repeating events into occurrences
│   ├── NotificationManager.swift Local notification scheduling
│   ├── AppSettings.swift        UserDefaults keys, shared AppState, calendar
│   └── SampleData.swift         First-launch seed content
└── Views/
    ├── Calendar/                Month grid, agenda, detail, editor
    ├── Calories/                Week strip, day log, food editor, quick add
    ├── Insights/                Charts and summary stats
    ├── Settings/                Goals, preferences, calendar management
    └── Shared/                  Ring, macro bar, date/color/number helpers
```

## Design notes

- **Persistence** is SwiftData with a single `ModelContainer`; if the store
  can't be opened the app falls back to an in-memory one rather than crashing
  on launch.
- **Recurring events** are stored once, as a rule. `RecurrenceEngine` expands
  them into `EventOccurrence` values for whatever date range a view needs,
  capped so an endless daily repeat can't loop forever. Nothing is written to
  the database per occurrence.
- **Reminders** for a repeating event are scheduled as a rolling window of the
  next 16 occurrences rather than one repeating trigger, which keeps
  "every weekday" and custom end dates accurate.
- **Shared date selection** lives in `AppState`, so picking a day on the
  calendar also moves the calorie log to that day, and vice versa.
- **Macros are stored per serving**, with totals derived by multiplying — so
  editing the serving count never loses the underlying nutrition data.

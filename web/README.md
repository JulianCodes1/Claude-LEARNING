# CalTrack (web)

The same calendar-plus-calorie-tracker as the iOS app in `ios/CalTrack`, rebuilt
as a single HTML file so it runs anywhere with a browser — including Linux,
where the Swift version can't be built.

## Running it

Open `web/caltrack.html` in any browser. That's the whole install:

```bash
xdg-open web/caltrack.html      # Linux
```

Or serve it, which some browsers prefer for local files:

```bash
python3 -m http.server 8000     # then visit http://localhost:8000/web/caltrack.html
```

There's also a published copy that works on a phone — open it in Safari on iOS
and use Share → Add to Home Screen to get an app icon and a full-screen window.

## What it does

**Calendar** — month grid with per-day event dots and a hairline showing how much
of that day's calorie goal was logged; day schedule; create/edit/delete events
with all-day, start/end, notes, location, and a color-coded calendar; repeats
(daily, weekdays, weekly, biweekly, monthly, yearly) with an optional end date.

**Calories** — daily ring against your goal, protein/carbs/fat bars, four meal
sections, per-serving nutrition with a servings multiplier, a check that flags
when macros don't add up to the calories entered, and quick add for saved and
recent foods.

**Insights** — calories per day over 14/30/90 days against a goal line, with
daily average, days logged, days at or under goal, streak, and the average
macro split across logged days.

**Settings** — calorie and macro goals with a 30/40/30 balance button, first day
of week, calendar management, backup export, and erase.

Keyboard: `←` / `→` move a day, `T` jumps to today.

## Storage

Data is kept in the browser's `localStorage`, so it works offline and stays on
the device. On the published copy it also syncs through the artifact's data
store when you're signed in, which is what keeps a phone and a laptop showing
the same log. The header chip says which of the two is active.

## Differences from the iOS version

- No local notifications — a web page can't reliably schedule reminders the way
  the native app does, so event alerts are omitted rather than faked.
- Recurring events are expanded on demand by the same rule-based approach, and
  the underlying data model matches the SwiftData one field for field, so the
  two stay conceptually in sync.

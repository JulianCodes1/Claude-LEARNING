import SwiftUI
import SwiftData
import UserNotifications

struct SettingsScreen: View {
    @Environment(\.modelContext) private var context

    @AppStorage(SettingsKey.dailyCalorieGoal) private var calorieGoal = SettingsDefault.dailyCalorieGoal
    @AppStorage(SettingsKey.proteinGoal) private var proteinGoal = SettingsDefault.proteinGoal
    @AppStorage(SettingsKey.carbGoal) private var carbGoal = SettingsDefault.carbGoal
    @AppStorage(SettingsKey.fatGoal) private var fatGoal = SettingsDefault.fatGoal
    @AppStorage(SettingsKey.firstWeekday) private var firstWeekday = Calendar.current.firstWeekday
    @AppStorage(SettingsKey.defaultAlert) private var defaultAlert = EventAlert.none.rawValue

    @State private var notifications = NotificationManager.shared
    @State private var isConfirmingErase = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    GoalField(title: "Daily calories", unit: "kcal", value: $calorieGoal)
                    GoalField(title: "Protein", unit: "g", value: $proteinGoal)
                    GoalField(title: "Carbs", unit: "g", value: $carbGoal)
                    GoalField(title: "Fat", unit: "g", value: $fatGoal)
                    Button("Balance macros for \(calorieGoal.calorieText) kcal") { balanceMacros() }
                } header: {
                    Text("Nutrition goals")
                } footer: {
                    Text("Balancing splits the calorie goal 30% protein, 40% carbs, 30% fat.")
                }

                Section("Calendar") {
                    Picker("Week starts on", selection: $firstWeekday) {
                        ForEach(Array(Calendar.current.weekdaySymbols.enumerated()), id: \.offset) { index, symbol in
                            Text(symbol).tag(index + 1)
                        }
                    }
                    Picker("Default alert", selection: $defaultAlert) {
                        ForEach(EventAlert.allCases) { option in
                            Text(option.label).tag(option.rawValue)
                        }
                    }
                    NavigationLink {
                        CategoryListView()
                    } label: {
                        Label("Calendars & colors", systemImage: "paintpalette")
                    }
                }

                Section {
                    LabeledContent("Reminders", value: notificationStatusText)
                    if notifications.authorizationStatus != .authorized {
                        Button("Allow notifications") {
                            Task { await notifications.requestAuthorization() }
                        }
                    }
                } header: {
                    Text("Notifications")
                } footer: {
                    Text("Event alerts are delivered as local notifications. If they are denied, enable them in iOS Settings.")
                }

                Section {
                    Button("Erase all data", role: .destructive) { isConfirmingErase = true }
                } footer: {
                    Text("CalTrack \(appVersion) · all data is stored on this device.")
                }
            }
            .navigationTitle("Settings")
            .task { await notifications.refreshAuthorizationStatus() }
            .confirmationDialog(
                "Delete every event and food entry?",
                isPresented: $isConfirmingErase,
                titleVisibility: .visible
            ) {
                Button("Erase Everything", role: .destructive) { eraseAll() }
                Button("Cancel", role: .cancel) {}
            }
        }
    }

    private var notificationStatusText: String {
        switch notifications.authorizationStatus {
        case .authorized, .provisional, .ephemeral: "Enabled"
        case .denied: "Denied"
        default: "Not asked yet"
        }
    }

    private var appVersion: String {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        return "v\(version)"
    }

    private func balanceMacros() {
        proteinGoal = (calorieGoal * 0.30 / 4).rounded()
        carbGoal = (calorieGoal * 0.40 / 4).rounded()
        fatGoal = (calorieGoal * 0.30 / 9).rounded()
    }

    private func eraseAll() {
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
        try? context.delete(model: CalendarEvent.self)
        try? context.delete(model: FoodEntry.self)
        try? context.save()
    }
}

private struct GoalField: View {
    let title: String
    let unit: String
    @Binding var value: Double

    var body: some View {
        HStack {
            Text(title)
            Spacer()
            TextField("0", value: $value, format: .number)
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.trailing)
                .frame(width: 90)
            Text(unit).foregroundStyle(.secondary).frame(width: 34, alignment: .leading)
        }
    }
}

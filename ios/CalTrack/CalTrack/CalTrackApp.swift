import SwiftUI
import SwiftData

@main
struct CalTrackApp: App {
    @State private var appState = AppState()

    /// One container for the whole app; SwiftData persists to the default store.
    let container: ModelContainer = {
        let schema = Schema([CalendarEvent.self, EventCategory.self, FoodEntry.self])
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
        do {
            return try ModelContainer(for: schema, configurations: [configuration])
        } catch {
            // A corrupt or migration-blocked store shouldn't hard-crash the app on
            // launch; fall back to an in-memory store so the UI still works.
            let fallback = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
            return try! ModelContainer(for: schema, configurations: [fallback])
        }
    }()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(appState)
                .task {
                    SampleData.seedIfNeeded(in: container.mainContext)
                    await NotificationManager.shared.refreshAuthorizationStatus()
                }
        }
        .modelContainer(container)
    }
}

struct RootView: View {
    @Environment(AppState.self) private var appState

    var body: some View {
        TabView {
            CalendarScreen()
                .tabItem { Label("Calendar", systemImage: "calendar") }

            CaloriesScreen()
                .tabItem { Label("Calories", systemImage: "flame.fill") }

            InsightsScreen()
                .tabItem { Label("Insights", systemImage: "chart.bar.fill") }

            SettingsScreen()
                .tabItem { Label("Settings", systemImage: "gearshape.fill") }
        }
    }
}

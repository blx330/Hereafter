import OSLog
import SwiftData
import SwiftUI

@main
struct HereafterApp: App {
    private let location = LocationService.shared
    private let clock = ClockService.shared
    private let container: ModelContainer

    init() {
        #if DEBUG
        if DebugLaunch.isUITesting, let seeded = try? DebugLaunch.makeSeededContainer(location: location, clock: clock) {
            container = seeded
            return
        }
        #endif
        container = Self.makeContainer()
    }

    var body: some Scene {
        WindowGroup {
            CapsuleMapView(location: location)
                .tint(Color(.accent))
                .environment(location)
                .environment(clock)
                .task { location.start() }
        }
        .modelContainer(container)
    }

    /// Falls back to an in-memory store rather than crashing if the on-disk store can't be opened.
    private static func makeContainer() -> ModelContainer {
        do {
            return try ModelContainer(for: Capsule.self)
        } catch {
            Logger(subsystem: "com.cindyli.Hereafter", category: "storage")
                .error("Persistent store failed, using in-memory: \(error.localizedDescription, privacy: .public)")
            do {
                return try ModelContainer(
                    for: Capsule.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
            } catch {
                fatalError("Unable to create even an in-memory ModelContainer: \(error)")
            }
        }
    }
}

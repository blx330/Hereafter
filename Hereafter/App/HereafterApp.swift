import SwiftData
import SwiftUI

@main
struct HereafterApp: App {
    private let location = LocationService.shared
    private let clock = ClockService.shared

    var body: some Scene {
        WindowGroup {
            CapsuleMapView(location: location)
                .environment(location)
                .environment(clock)
                .task { location.start() }
        }
        .modelContainer(for: Capsule.self)
    }
}

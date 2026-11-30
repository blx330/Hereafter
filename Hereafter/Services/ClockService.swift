import Foundation
import Observation

/// Source of "now" for the whole app. Debug settings can shift it; time keeps ticking from the override.
///
/// Named `ClockService` (not `Clock`) to avoid shadowing Swift's standard-library `Clock` protocol.
@Observable
final class ClockService {
    static let shared = ClockService()

    @ObservationIgnored private let wallClock: () -> Date
    private var offset: TimeInterval?

    init(wallClock: @escaping () -> Date = Date.init) {
        self.wallClock = wallClock
    }

    var now: Date {
        let real = wallClock()
        guard let offset else { return real }
        return real.addingTimeInterval(offset)
    }

    var isOverridden: Bool { offset != nil }

    func override(to date: Date) {
        offset = date.timeIntervalSince(wallClock())
    }

    func clearOverride() {
        offset = nil
    }
}

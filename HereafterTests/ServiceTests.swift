import CoreLocation
import Foundation
import Testing

@testable import Hereafter

/// Mutable fake for the wall clock.
private final class FakeWallClock {
    var date: Date
    init(_ date: Date) { self.date = date }
}

@Suite("ClockService")
struct ClockServiceTests {
    private let base = Date(timeIntervalSince1970: 1_800_000_000)

    @Test func reportsRealTimeWithoutOverride() {
        let wall = FakeWallClock(base)
        let clock = ClockService(wallClock: { wall.date })
        #expect(clock.now == base)
        #expect(!clock.isOverridden)
    }

    @Test func overrideShiftsNowAndKeepsTicking() {
        let wall = FakeWallClock(base)
        let clock = ClockService(wallClock: { wall.date })
        let target = base.addingTimeInterval(86_400 * 30)

        clock.override(to: target)
        #expect(clock.isOverridden)
        #expect(clock.now == target)

        wall.date = base.addingTimeInterval(60)
        #expect(clock.now == target.addingTimeInterval(60))
    }

    @Test func clearingOverrideRestoresRealTime() {
        let wall = FakeWallClock(base)
        let clock = ClockService(wallClock: { wall.date })
        clock.override(to: base.addingTimeInterval(-3_600))
        clock.clearOverride()
        #expect(clock.now == base)
        #expect(!clock.isOverridden)
    }
}

@Suite("LocationService")
struct LocationServiceTests {
    private let capsule = CLLocationCoordinate2D(latitude: 39.9522, longitude: -75.1932)

    @Test func distanceIsNilWithoutAnyLocation() {
        let service = LocationService()
        #expect(service.currentLocation == nil)
        #expect(service.distance(to: capsule) == nil)
    }

    @Test func overrideTakesPrecedenceOverDeviceLocation() {
        let service = LocationService()
        service.deviceLocation = CLLocation(latitude: 0, longitude: 0)
        service.overrideCoordinate = capsule
        #expect(service.isOverridden)
        #expect(service.distance(to: capsule)! < 1)
    }

    @Test func fallsBackToDeviceLocationWhenOverrideCleared() {
        let service = LocationService()
        service.deviceLocation = CLLocation(latitude: capsule.latitude, longitude: capsule.longitude)
        service.overrideCoordinate = CLLocationCoordinate2D(latitude: 0, longitude: 0)
        service.overrideCoordinate = nil
        #expect(!service.isOverridden)
        #expect(service.distance(to: capsule)! < 1)
    }

    @Test func distanceIsRoughlyCorrect() {
        let service = LocationService()
        // ~111 m north of the capsule (0.001° latitude).
        service.overrideCoordinate = CLLocationCoordinate2D(
            latitude: capsule.latitude + 0.001, longitude: capsule.longitude)
        let d = service.distance(to: capsule)!
        #expect((100...120).contains(d))
    }
}

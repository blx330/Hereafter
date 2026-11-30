import CoreLocation
import Foundation
import Testing

@testable import Hereafter

@Suite("SettingsViewModel")
struct SettingsViewModelTests {
    private let base = Date(timeIntervalSince1970: 1_800_000_000)

    private func makeSUT() -> (SettingsViewModel, LocationService, ClockService) {
        let location = LocationService()
        let now = base
        let clock = ClockService(wallClock: { now })
        return (SettingsViewModel(location: location, clock: clock), location, clock)
    }

    @Test func applyingValidCoordinatesOverridesLocation() {
        let (vm, location, _) = makeSUT()
        vm.latitudeText = "39.9522"
        vm.longitudeText = " -75.1932 "
        vm.applyCoordinateText()
        #expect(vm.coordinateError == nil)
        #expect(location.overrideCoordinate?.latitude == 39.9522)
        #expect(location.overrideCoordinate?.longitude == -75.1932)
        #expect(vm.isLocationOverridden)
    }

    @Test(arguments: [("abc", "0"), ("91", "0"), ("0", "-180.5"), ("", "")])
    func rejectsInvalidCoordinates(lat: String, lon: String) {
        let (vm, location, _) = makeSUT()
        vm.latitudeText = lat
        vm.longitudeText = lon
        vm.applyCoordinateText()
        #expect(vm.coordinateError != nil)
        #expect(location.overrideCoordinate == nil)
    }

    @Test func turningLocationOverrideOffClearsIt() {
        let (vm, location, _) = makeSUT()
        vm.move(to: CLLocationCoordinate2D(latitude: 1, longitude: 2))
        #expect(vm.isLocationOverridden)
        #expect(vm.latitudeText == "1.000000")
        vm.isLocationOverridden = false
        #expect(location.overrideCoordinate == nil)
    }

    @Test func turningLocationOverrideOnStartsFromCurrentLocation() {
        let (vm, location, _) = makeSUT()
        location.deviceLocation = CLLocation(latitude: 10, longitude: 20)
        vm.isLocationOverridden = true
        #expect(location.overrideCoordinate?.latitude == 10)
        #expect(location.overrideCoordinate?.longitude == 20)
    }

    @Test func dateOverrideDrivesClock() {
        let (vm, _, clock) = makeSUT()
        let target = base.addingTimeInterval(86_400 * 365)
        vm.isDateOverridden = true
        vm.overrideDate = target
        #expect(clock.isOverridden)
        #expect(clock.now == target)

        vm.isDateOverridden = false
        #expect(!clock.isOverridden)
        #expect(clock.now == base)
    }
}

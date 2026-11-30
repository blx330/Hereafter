import CoreLocation
import Foundation
import Observation

/// Drives the debug overrides. All state lives in the shared services, so every screen sees changes at once.
@Observable
final class SettingsViewModel {
    /// Used when enabling the override before Core Location has produced a fix (Penn's College Green).
    static let fallbackCoordinate = CLLocationCoordinate2D(latitude: 39.9522, longitude: -75.1932)

    var latitudeText = ""
    var longitudeText = ""
    private(set) var coordinateError: String?
    private var selectedDate: Date

    @ObservationIgnored let location: LocationService
    @ObservationIgnored let clock: ClockService

    init(location: LocationService, clock: ClockService) {
        self.location = location
        self.clock = clock
        self.selectedDate = clock.now
        if let coordinate = location.overrideCoordinate { fillText(from: coordinate) }
    }

    var isLocationOverridden: Bool {
        get { location.isOverridden }
        set {
            if newValue {
                move(to: location.deviceLocation?.coordinate ?? Self.fallbackCoordinate)
            } else {
                location.overrideCoordinate = nil
                coordinateError = nil
            }
        }
    }

    var isDateOverridden: Bool {
        get { clock.isOverridden }
        set {
            if newValue {
                selectedDate = clock.now
                clock.override(to: selectedDate)
            } else {
                clock.clearOverride()
            }
        }
    }

    var overrideDate: Date {
        get { selectedDate }
        set {
            selectedDate = newValue
            if clock.isOverridden { clock.override(to: newValue) }
        }
    }

    func applyCoordinateText() {
        let trimmed = { (text: String) in text.trimmingCharacters(in: .whitespacesAndNewlines) }
        guard let lat = Double(trimmed(latitudeText)), let lon = Double(trimmed(longitudeText)) else {
            coordinateError = "Enter numeric latitude and longitude."
            return
        }
        let coordinate = CLLocationCoordinate2D(latitude: lat, longitude: lon)
        guard CLLocationCoordinate2DIsValid(coordinate) else {
            coordinateError = "Latitude must be −90…90 and longitude −180…180."
            return
        }
        move(to: coordinate)
    }

    func move(to coordinate: CLLocationCoordinate2D) {
        location.overrideCoordinate = coordinate
        coordinateError = nil
        fillText(from: coordinate)
    }

    private func fillText(from coordinate: CLLocationCoordinate2D) {
        latitudeText = String(format: "%.6f", coordinate.latitude)
        longitudeText = String(format: "%.6f", coordinate.longitude)
    }
}

import CoreLocation
import Observation

/// Shared wrapper around `CLLocationManager`. Debug settings can override the reported location.
@Observable
final class LocationService: NSObject {
    static let shared = LocationService()

    /// Latest fix from Core Location.
    var deviceLocation: CLLocation?
    /// Debug-only fake position; takes precedence over `deviceLocation` when set.
    var overrideCoordinate: CLLocationCoordinate2D?
    private(set) var authorizationStatus: CLAuthorizationStatus

    @ObservationIgnored private let manager: CLLocationManager

    override init() {
        manager = CLLocationManager()
        authorizationStatus = manager.authorizationStatus
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBest
        manager.distanceFilter = 5
    }

    var isOverridden: Bool { overrideCoordinate != nil }

    var currentLocation: CLLocation? {
        if let overrideCoordinate {
            return CLLocation(latitude: overrideCoordinate.latitude, longitude: overrideCoordinate.longitude)
        }
        return deviceLocation
    }

    var isAuthorized: Bool {
        authorizationStatus == .authorizedWhenInUse || authorizationStatus == .authorizedAlways
    }

    var isDenied: Bool {
        authorizationStatus == .denied || authorizationStatus == .restricted
    }

    func distance(to coordinate: CLLocationCoordinate2D) -> CLLocationDistance? {
        guard let currentLocation else { return nil }
        return currentLocation.distance(from: CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude))
    }

    /// Requests permission if needed and begins updates once authorized.
    func start() {
        switch manager.authorizationStatus {
        case .notDetermined:
            manager.requestWhenInUseAuthorization()
        case .authorizedWhenInUse, .authorizedAlways:
            manager.startUpdatingLocation()
        default:
            break
        }
    }
}

extension LocationService: CLLocationManagerDelegate {
    // CLLocationManager calls back on the thread it was created on; `shared` is created on the main actor.
    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        MainActor.assumeIsolated {
            authorizationStatus = status
            if isAuthorized { self.manager.startUpdatingLocation() }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let latest = locations.last else { return }
        MainActor.assumeIsolated {
            deviceLocation = latest
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: any Error) {
        // Transient failures (e.g. kCLErrorLocationUnknown) are expected; keep the last good fix.
    }
}

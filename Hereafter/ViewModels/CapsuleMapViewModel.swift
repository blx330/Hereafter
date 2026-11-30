import MapKit
import Observation
import SwiftUI

@Observable
final class CapsuleMapViewModel {
    var position: MapCameraPosition = .userLocation(fallback: .automatic)
    var selectedCapsule: Capsule?
    var isShowingCreate = false

    @ObservationIgnored let location: LocationService

    init(location: LocationService) {
        self.location = location
    }

    var canBury: Bool { location.currentLocation != nil }

    var buryHint: String? {
        guard !canBury else { return nil }
        if location.isDenied { return "Turn on location access to bury a capsule." }
        return "Finding your location…"
    }

    func buryTapped() {
        guard canBury else { return }
        isShowingCreate = true
    }

    /// Follows the debug override when set; otherwise tracks the real user location.
    func recenter() {
        if let coordinate = location.overrideCoordinate {
            position = .region(MKCoordinateRegion(center: coordinate, latitudinalMeters: 800, longitudinalMeters: 800))
        } else {
            position = .userLocation(fallback: .automatic)
        }
    }
}

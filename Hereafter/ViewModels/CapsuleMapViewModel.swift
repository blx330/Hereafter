import MapKit
import Observation
import SwiftData
import SwiftUI

@Observable
final class CapsuleMapViewModel {
    var position: MapCameraPosition = .userLocation(fallback: .automatic)
    var selectedCapsule: Capsule?
    var isShowingCreate = false
    var errorMessage: String?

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

    /// Works on sealed capsules too. Leaves the detail screen before deleting, so that screen never
    /// renders a deleted model. On failure the capsule is restored and the error is shown on the map.
    @discardableResult
    func delete(_ capsule: Capsule, in context: ModelContext) -> Bool {
        if selectedCapsule == capsule { selectedCapsule = nil }
        context.delete(capsule)
        do {
            try context.save()
            errorMessage = nil
            return true
        } catch {
            context.rollback()
            errorMessage = "Couldn't delete the capsule: \(error.localizedDescription)"
            return false
        }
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

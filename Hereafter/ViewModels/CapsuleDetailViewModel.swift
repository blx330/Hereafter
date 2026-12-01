import CoreLocation
import Foundation
import Observation
import SwiftData
import UIKit

struct ChecklistItem: Identifiable, Equatable {
    let id: String
    let title: String
    let isMet: Bool
}

@Observable
final class CapsuleDetailViewModel {
    let capsule: Capsule
    /// Decoded once; decoding in `body` would re-run on every location tick.
    let photo: UIImage?
    var errorMessage: String?
    @ObservationIgnored let location: LocationService
    @ObservationIgnored let clock: ClockService
    @ObservationIgnored private let calendar: Calendar

    init(capsule: Capsule, location: LocationService, clock: ClockService, calendar: Calendar = .current) {
        self.capsule = capsule
        self.photo = UIImage(data: capsule.photoData)
        self.location = location
        self.clock = clock
        self.calendar = calendar
    }

    var distance: CLLocationDistance? { location.distance(to: capsule.coordinate) }

    var distanceText: String {
        Self.distanceText(distance: distance, isLocationDenied: location.isDenied)
    }

    /// Pure so the denied case is testable without faking Core Location's authorization.
    static func distanceText(distance: CLLocationDistance?, isLocationDenied: Bool) -> String {
        guard let distance else { return isLocationDenied ? "Location access is off" : "Locating…" }
        if distance <= Proximity.unlockRadius { return "You're here" }
        let measurement = Measurement(value: distance, unit: UnitLength.meters)
        return measurement.formatted(.measurement(width: .abbreviated, usage: .road)) + " away"
    }

    var blurRadius: Double { Proximity.blurRadius(distance: distance) }
    var warmth: Double { Proximity.warmth(distance: distance) }

    var status: UnlockStatus {
        UnlockStatus(
            isTimeConditionMet: UnlockRules.isTimeConditionMet(
                capsule.unlockCondition, createdAt: capsule.createdAt, unlockDate: capsule.unlockDate,
                now: clock.now, calendar: calendar),
            distance: distance)
    }

    var checklist: [ChecklistItem] {
        let status = status
        let timeTitle: String
        switch capsule.unlockCondition {
        case .date:
            let date = capsule.unlockDate?.formatted(date: .abbreviated, time: .shortened) ?? "—"
            timeTitle = "On or after \(date)"
        case .nextVisit:
            timeTitle = "Come back on a later day"
        }
        return [
            ChecklistItem(id: "place", title: "Be within \(Int(Proximity.unlockRadius)) m of the spot",
                          isMet: status.isWithinRange),
            ChecklistItem(id: "time", title: timeTitle, isMet: status.isTimeConditionMet),
        ]
    }

    var canOpen: Bool { !capsule.isOpened && status.canOpen }

    @discardableResult
    func open(in context: ModelContext) -> Bool {
        guard canOpen else { return false }
        capsule.open(at: clock.now)
        do {
            try context.save()
            return true
        } catch {
            context.rollback()
            errorMessage = "Couldn't open the capsule: \(error.localizedDescription)"
            return false
        }
    }
}

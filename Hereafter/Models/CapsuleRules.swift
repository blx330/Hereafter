import CoreLocation
import Foundation

/// Pure distance → presentation mapping. Kept free of UI and services so it's unit-testable.
nonisolated enum Proximity {
    static let unlockRadius: CLLocationDistance = 50
    static let farDistance: CLLocationDistance = 1_000
    static let maxBlur: Double = 40
    static let minBlur: Double = 6

    /// Blur stays heavy until you're close; it never reaches zero while the capsule is sealed.
    static func blurRadius(distance: CLLocationDistance?) -> Double {
        minBlur + (maxBlur - minBlur) * (1 - warmth(distance: distance))
    }

    /// 0 = cold (unknown location or ≥ `farDistance` away), 1 = within `unlockRadius`.
    static func warmth(distance: CLLocationDistance?) -> Double {
        guard let distance, !distance.isNaN else { return 0 }
        let span = farDistance - unlockRadius
        let progress = (distance - unlockRadius) / span
        return 1 - min(max(progress, 0), 1)
    }
}

nonisolated enum UnlockRules {
    static func isTimeConditionMet(
        _ condition: UnlockCondition,
        createdAt: Date,
        unlockDate: Date?,
        now: Date,
        calendar: Calendar = .current
    ) -> Bool {
        switch condition {
        case .date:
            guard let unlockDate else { return true }
            return now >= unlockDate
        case .nextVisit:
            return now > createdAt && !calendar.isDate(now, inSameDayAs: createdAt)
        }
    }
}

nonisolated struct UnlockStatus: Equatable, Sendable {
    let isTimeConditionMet: Bool
    let distance: CLLocationDistance?

    var isWithinRange: Bool {
        guard let distance else { return false }
        return distance <= Proximity.unlockRadius
    }

    var canOpen: Bool { isTimeConditionMet && isWithinRange }
}

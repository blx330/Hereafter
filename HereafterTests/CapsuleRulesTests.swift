import CoreLocation
import Foundation
import Testing

@testable import Hereafter

@Suite("Proximity")
struct ProximityTests {
    @Test func blurIsMaximalWhenLocationUnknown() {
        #expect(Proximity.blurRadius(distance: nil) == Proximity.maxBlur)
    }

    @Test func blurIsMaximalAtOrBeyondFarDistance() {
        #expect(Proximity.blurRadius(distance: Proximity.farDistance) == Proximity.maxBlur)
        #expect(Proximity.blurRadius(distance: 50_000) == Proximity.maxBlur)
    }

    @Test func blurIsMinimalInsideUnlockRadius() {
        #expect(Proximity.blurRadius(distance: 0) == Proximity.minBlur)
        #expect(Proximity.blurRadius(distance: Proximity.unlockRadius) == Proximity.minBlur)
    }

    @Test func blurShrinksMonotonicallyAsYouApproach() {
        let distances: [CLLocationDistance] = [900, 600, 300, 100]
        let radii = distances.map { Proximity.blurRadius(distance: $0) }
        #expect(radii == radii.sorted(by: >))
        #expect(Set(radii).count == radii.count)
    }

    @Test func warmthIsZeroWhenUnknownOrFar() {
        #expect(Proximity.warmth(distance: nil) == 0)
        #expect(Proximity.warmth(distance: Proximity.farDistance) == 0)
        #expect(Proximity.warmth(distance: 10_000) == 0)
    }

    @Test func warmthIsFullInsideUnlockRadius() {
        #expect(Proximity.warmth(distance: 0) == 1)
        #expect(Proximity.warmth(distance: Proximity.unlockRadius) == 1)
    }

    @Test func warmthIsHalfwayAtMidpoint() {
        let mid = (Proximity.unlockRadius + Proximity.farDistance) / 2
        #expect(abs(Proximity.warmth(distance: mid) - 0.5) < 1e-9)
    }

    @Test func negativeOrNonFiniteDistancesAreTreatedSafely() {
        #expect(Proximity.warmth(distance: -5) == 1)
        #expect(Proximity.warmth(distance: .nan) == 0)
        #expect(Proximity.blurRadius(distance: .infinity) == Proximity.maxBlur)
    }
}

@Suite("UnlockRules")
struct UnlockRulesTests {
    private var calendar: Calendar {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "America/New_York")!
        return cal
    }

    private func date(_ y: Int, _ m: Int, _ d: Int, _ h: Int = 12) -> Date {
        calendar.date(from: DateComponents(year: y, month: m, day: d, hour: h))!
    }

    @Test func dateConditionMetOnlyOnceUnlockDateHasPassed() {
        let created = date(2026, 11, 1)
        let unlock = date(2026, 12, 25)
        #expect(!UnlockRules.isTimeConditionMet(
            .date, createdAt: created, unlockDate: unlock, now: date(2026, 12, 24), calendar: calendar))
        #expect(UnlockRules.isTimeConditionMet(
            .date, createdAt: created, unlockDate: unlock, now: unlock, calendar: calendar))
        #expect(UnlockRules.isTimeConditionMet(
            .date, createdAt: created, unlockDate: unlock, now: date(2027, 1, 1), calendar: calendar))
    }

    @Test func dateConditionWithoutUnlockDateDoesNotLockForever() {
        #expect(UnlockRules.isTimeConditionMet(
            .date, createdAt: date(2026, 11, 1), unlockDate: nil, now: date(2026, 11, 1), calendar: calendar))
    }

    @Test func nextVisitIsNotMetOnTheSameDay() {
        let created = date(2026, 11, 1, 9)
        #expect(!UnlockRules.isTimeConditionMet(
            .nextVisit, createdAt: created, unlockDate: nil, now: date(2026, 11, 1, 23), calendar: calendar))
    }

    @Test func nextVisitIsMetOnAnyLaterDay() {
        let created = date(2026, 11, 1, 23)
        #expect(UnlockRules.isTimeConditionMet(
            .nextVisit, createdAt: created, unlockDate: nil, now: date(2026, 11, 2, 0), calendar: calendar))
    }

    @Test func nextVisitIsNotMetIfClockIsBeforeBurial() {
        let created = date(2026, 11, 5)
        #expect(!UnlockRules.isTimeConditionMet(
            .nextVisit, createdAt: created, unlockDate: nil, now: date(2026, 11, 1), calendar: calendar))
    }

    @Test func statusRequiresBothTimeAndRange() {
        let met = UnlockStatus(isTimeConditionMet: true, distance: 49)
        let far = UnlockStatus(isTimeConditionMet: true, distance: 51)
        let early = UnlockStatus(isTimeConditionMet: false, distance: 10)
        let unknown = UnlockStatus(isTimeConditionMet: true, distance: nil)
        #expect(met.canOpen)
        #expect(!far.canOpen)
        #expect(!early.canOpen)
        #expect(!unknown.canOpen)
        #expect(UnlockStatus(isTimeConditionMet: true, distance: 50).isWithinRange)
    }
}

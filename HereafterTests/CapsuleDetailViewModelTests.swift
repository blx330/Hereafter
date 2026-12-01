import CoreLocation
import Foundation
import SwiftData
import Testing

@testable import Hereafter

@Suite("CapsuleDetailViewModel")
struct CapsuleDetailViewModelTests {
    private let spot = CLLocationCoordinate2D(latitude: 39.9522, longitude: -75.1932)
    private let buried = Date(timeIntervalSince1970: 1_800_000_000)

    struct SUT {
        let vm: CapsuleDetailViewModel
        let capsule: Capsule
        let location: LocationService
        let clock: ClockService
        let context: ModelContext
        let container: ModelContainer
    }

    private func makeSUT(condition: UnlockCondition = .date, unlockIn: TimeInterval = 86_400) throws -> SUT {
        let container = try ModelContainer(
            for: Capsule.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        let capsule = Capsule(
            photoData: Data(), note: "hi", coordinate: spot, createdAt: buried,
            unlockCondition: condition, unlockDate: condition == .date ? buried.addingTimeInterval(unlockIn) : nil)
        container.mainContext.insert(capsule)
        let location = LocationService()
        let now = buried
        let clock = ClockService(wallClock: { now })
        let vm = CapsuleDetailViewModel(capsule: capsule, location: location, clock: clock)
        return SUT(vm: vm, capsule: capsule, location: location, clock: clock,
                   context: container.mainContext, container: container)
    }

    private func move(_ location: LocationService, metersNorth: Double) {
        location.overrideCoordinate = CLLocationCoordinate2D(
            latitude: spot.latitude + metersNorth / 111_000, longitude: spot.longitude)
    }

    @Test func unknownLocationIsFullyBlurredAndLocked() throws {
        let sut = try makeSUT()
        #expect(sut.vm.distance == nil)
        #expect(sut.vm.blurRadius == Proximity.maxBlur)
        #expect(!sut.vm.canOpen)
    }

    @Test func distanceTextExplainsWhyThereIsNoDistance() {
        #expect(CapsuleDetailViewModel.distanceText(distance: nil, isLocationDenied: false) == "Locating…")
        #expect(CapsuleDetailViewModel.distanceText(distance: nil, isLocationDenied: true) == "Location access is off")
    }

    /// A debug override still yields a distance while the real permission is denied.
    @Test func distanceTextPrefersAKnownDistanceOverDeniedStatus() {
        #expect(CapsuleDetailViewModel.distanceText(distance: 10, isLocationDenied: true) == "You're here")
    }

    @Test func checklistReflectsEachCondition() throws {
        let sut = try makeSUT()
        move(sut.location, metersNorth: 500)
        #expect(sut.vm.checklist.map(\.isMet) == [false, false])

        move(sut.location, metersNorth: 10)
        #expect(sut.vm.checklist.map(\.isMet) == [true, false])

        sut.clock.override(to: sut.buriedPlus(days: 2))
        #expect(sut.vm.checklist.map(\.isMet) == [true, true])
        #expect(sut.vm.canOpen)
    }

    @Test func blurShrinksAsYouApproach() throws {
        let sut = try makeSUT()
        move(sut.location, metersNorth: 800)
        let far = sut.vm.blurRadius
        move(sut.location, metersNorth: 200)
        #expect(sut.vm.blurRadius < far)
        #expect(sut.vm.warmth > 0)
    }

    @Test func openRefusedUntilConditionsMet() throws {
        let sut = try makeSUT()
        move(sut.location, metersNorth: 10)
        #expect(!sut.vm.open(in: sut.context))
        #expect(!sut.capsule.isOpened)
    }

    @Test func openMarksCapsuleOpenedAtClockTime() throws {
        let sut = try makeSUT(condition: .nextVisit)
        move(sut.location, metersNorth: 5)
        let later = sut.buriedPlus(days: 1)
        sut.clock.override(to: later)

        #expect(sut.vm.open(in: sut.context))
        #expect(sut.capsule.isOpened)
        let openedAt = try #require(sut.capsule.openedAt)
        #expect(abs(openedAt.timeIntervalSince(later)) < 1)
        withExtendedLifetime(sut.container) {}
    }
}

extension CapsuleDetailViewModelTests.SUT {
    func buriedPlus(days: Int) -> Date { capsule.createdAt.addingTimeInterval(Double(days) * 86_400) }
}

import CoreLocation
import Foundation
import SwiftData
import Testing

@testable import Hereafter

@Suite("CapsuleMapViewModel")
struct CapsuleMapViewModelTests {
    @Test func cannotBuryWithoutALocation() {
        let vm = CapsuleMapViewModel(location: LocationService())
        #expect(!vm.canBury)
        #expect(vm.buryHint != nil)
        vm.buryTapped()
        #expect(!vm.isShowingCreate)
    }

    @Test func buryOpensCreateSheetOnceLocated() {
        let location = LocationService()
        location.overrideCoordinate = CLLocationCoordinate2D(latitude: 39.95, longitude: -75.19)
        let vm = CapsuleMapViewModel(location: location)
        #expect(vm.canBury)
        #expect(vm.buryHint == nil)
        vm.buryTapped()
        #expect(vm.isShowingCreate)
    }

    private func makeStore() throws -> (ModelContainer, Capsule) {
        let container = try ModelContainer(
            for: Capsule.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        let capsule = Capsule(
            photoData: Data(), note: "Bench by the lake",
            coordinate: CLLocationCoordinate2D(latitude: 39.95, longitude: -75.19),
            createdAt: Date(timeIntervalSince1970: 1_800_000_000), unlockCondition: .nextVisit, unlockDate: nil)
        container.mainContext.insert(capsule)
        try container.mainContext.save()
        return (container, capsule)
    }

    private func storedCount(_ context: ModelContext) throws -> Int {
        try context.fetchCount(FetchDescriptor<Capsule>())
    }

    /// Sealed capsules must be deletable: you can change your mind about what you buried.
    @Test func deletingASealedCapsuleRemovesItAndLeavesTheDetailScreen() throws {
        let (container, capsule) = try makeStore()
        let context = container.mainContext
        let vm = CapsuleMapViewModel(location: LocationService())
        vm.selectedCapsule = capsule
        #expect(!capsule.isOpened)

        #expect(vm.delete(capsule, in: context))
        #expect(try storedCount(context) == 0)
        #expect(vm.selectedCapsule == nil)
        #expect(vm.errorMessage == nil)
    }

    @Test func deletingAnOpenedCapsuleRemovesIt() throws {
        let (container, capsule) = try makeStore()
        let context = container.mainContext
        capsule.open(at: Date(timeIntervalSince1970: 1_900_000_000))
        let vm = CapsuleMapViewModel(location: LocationService())
        vm.selectedCapsule = capsule

        #expect(vm.delete(capsule, in: context))
        #expect(try storedCount(context) == 0)
        #expect(vm.selectedCapsule == nil)
    }

    @Test func deletingOneCapsuleLeavesTheOthers() throws {
        let (container, capsule) = try makeStore()
        let context = container.mainContext
        let other = Capsule(
            photoData: Data(), note: "Other", coordinate: capsule.coordinate,
            createdAt: capsule.createdAt, unlockCondition: .nextVisit, unlockDate: nil)
        context.insert(other)
        try context.save()
        let vm = CapsuleMapViewModel(location: LocationService())

        #expect(vm.delete(capsule, in: context))
        let remaining = try context.fetch(FetchDescriptor<Capsule>())
        #expect(remaining.map(\.id) == [other.id])
    }
}

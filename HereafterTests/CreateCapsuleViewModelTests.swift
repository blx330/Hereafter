import CoreLocation
import Foundation
import SwiftData
import Testing
import UIKit

@testable import Hereafter

@Suite("CreateCapsuleViewModel")
struct CreateCapsuleViewModelTests {
    private let here = CLLocationCoordinate2D(latitude: 39.9522, longitude: -75.1932)
    private let fixedNow = Date(timeIntervalSince1970: 1_800_000_000)

    /// Returns the container too: a `ModelContext` traps if its container is deallocated.
    private func makeSUT(located: Bool = true) throws -> (CreateCapsuleViewModel, ModelContext, ModelContainer) {
        let location = LocationService()
        if located { location.overrideCoordinate = here }
        let now = fixedNow
        let clock = ClockService(wallClock: { now })
        let container = try ModelContainer(
            for: Capsule.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        return (CreateCapsuleViewModel(location: location, clock: clock), container.mainContext, container)
    }

    private var samplePNG: Data {
        UIGraphicsImageRenderer(size: CGSize(width: 40, height: 30)).pngData { ctx in
            UIColor.blue.setFill()
            ctx.fill(CGRect(x: 0, y: 0, width: 40, height: 30))
        }
    }

    @Test func requiresAPhoto() throws {
        let (vm, _, _) = try makeSUT()
        #expect(!vm.canSave)
        #expect(vm.validationMessage == "Choose a photo to bury.")
    }

    @Test func requiresAFutureDateForDateCondition() async throws {
        let (vm, _, _) = try makeSUT()
        await vm.setPhoto(rawData: samplePNG)
        vm.condition = .date
        vm.unlockDate = fixedNow.addingTimeInterval(-60)
        #expect(!vm.canSave)
        vm.unlockDate = fixedNow.addingTimeInterval(3_600)
        #expect(vm.canSave)
    }

    @Test func requiresALocation() async throws {
        let (vm, _, _) = try makeSUT(located: false)
        await vm.setPhoto(rawData: samplePNG)
        #expect(!vm.canSave)
        #expect(vm.validationMessage != nil)
    }

    @Test func invalidImageDataSurfacesAnError() async throws {
        let (vm, _, _) = try makeSUT()
        await vm.setPhoto(rawData: Data("nope".utf8))
        #expect(vm.photoData == nil)
        #expect(vm.errorMessage != nil)
    }

    @Test func savePersistsCapsuleAtCurrentLocationAndTime() async throws {
        let (vm, context, container) = try makeSUT()
        await vm.setPhoto(rawData: samplePNG)
        vm.note = "Dear future me"
        vm.condition = .nextVisit

        #expect(vm.save(in: context))

        let saved = try context.fetch(FetchDescriptor<Capsule>())
        #expect(saved.count == 1)
        let capsule = try #require(saved.first)
        #expect(capsule.note == "Dear future me")
        #expect(capsule.createdAt == fixedNow)
        #expect(capsule.unlockCondition == .nextVisit)
        #expect(capsule.unlockDate == nil)
        #expect(abs(capsule.latitude - here.latitude) < 1e-9)
        #expect(!capsule.photoData.isEmpty)
        withExtendedLifetime(container) {}
    }

    @Test func saveRefusesInvalidDraft() throws {
        let (vm, context, container) = try makeSUT()
        #expect(!vm.save(in: context))
        #expect(try context.fetchCount(FetchDescriptor<Capsule>()) == 0)
        withExtendedLifetime(container) {}
    }
}

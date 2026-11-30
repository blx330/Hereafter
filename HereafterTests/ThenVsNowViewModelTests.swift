import CoreLocation
import Foundation
import SwiftData
import Testing
import UIKit

@testable import Hereafter

@Suite("ThenVsNowViewModel")
struct ThenVsNowViewModelTests {
    private func makeSUT() throws -> (ThenVsNowViewModel, Capsule, ModelContext, ModelContainer) {
        let container = try ModelContainer(
            for: Capsule.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "UTC")!
        let created = cal.date(from: DateComponents(year: 2026, month: 6, day: 3))!
        let opened = cal.date(from: DateComponents(year: 2027, month: 11, day: 20))!
        let capsule = Capsule(
            photoData: png(.red), note: "Dear future me",
            coordinate: CLLocationCoordinate2D(latitude: 0, longitude: 0),
            createdAt: created, unlockCondition: .nextVisit, unlockDate: nil)
        capsule.open(at: opened)
        container.mainContext.insert(capsule)
        let vm = ThenVsNowViewModel(capsule: capsule, timeZone: cal.timeZone, locale: Locale(identifier: "en_US"))
        return (vm, capsule, container.mainContext, container)
    }

    private func png(_ color: UIColor) -> Data {
        UIGraphicsImageRenderer(size: CGSize(width: 20, height: 20)).pngData { ctx in
            color.setFill()
            ctx.fill(CGRect(x: 0, y: 0, width: 20, height: 20))
        }
    }

    @Test func startsSplitInTheMiddleWithNoNowPhoto() throws {
        let (vm, _, _, container) = try makeSUT()
        #expect(vm.split == 0.5)
        #expect(vm.thenImage != nil)
        #expect(vm.nowImage == nil)
        withExtendedLifetime(container) {}
    }

    @Test func dragUpdatesSplitClampedToBounds() throws {
        let (vm, _, _, container) = try makeSUT()
        vm.drag(toX: 75, width: 300)
        #expect(vm.split == 0.25)
        vm.drag(toX: -40, width: 300)
        #expect(vm.split == 0)
        vm.drag(toX: 900, width: 300)
        #expect(vm.split == 1)
        vm.drag(toX: 10, width: 0)
        #expect(vm.split == 1, "zero width must not divide by zero")
        withExtendedLifetime(container) {}
    }

    @Test func dateRangeSpansBuriedToOpened() throws {
        let (vm, _, _, container) = try makeSUT()
        #expect(vm.dateRangeText == "Jun 2026 → Nov 2027")
        withExtendedLifetime(container) {}
    }

    @Test func pickingNewPhotoPersistsIt() async throws {
        let (vm, capsule, context, container) = try makeSUT()
        await vm.setNewPhoto(rawData: png(.green), in: context)
        #expect(vm.nowImage != nil)
        #expect(capsule.newPhotoData != nil)
        #expect(!context.hasChanges)
        withExtendedLifetime(container) {}
    }

    @Test func invalidNewPhotoLeavesCapsuleUntouched() async throws {
        let (vm, capsule, context, container) = try makeSUT()
        await vm.setNewPhoto(rawData: Data("x".utf8), in: context)
        #expect(vm.errorMessage != nil)
        #expect(capsule.newPhotoData == nil)
        withExtendedLifetime(container) {}
    }
}

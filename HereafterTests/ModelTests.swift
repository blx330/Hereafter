import CoreLocation
import Foundation
import SwiftData
import Testing
import UIKit

@testable import Hereafter

@Suite("ImageDownscaler")
struct ImageDownscalerTests {
    private func pngData(width: Int, height: Int) -> Data {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: width, height: height), format: format)
        return renderer.pngData { ctx in
            UIColor.orange.setFill()
            ctx.fill(CGRect(x: 0, y: 0, width: width, height: height))
        }
    }

    @Test func shrinksLargeImagesToMaxDimensionPreservingAspect() throws {
        let data = try #require(ImageDownscaler.jpegData(from: pngData(width: 4000, height: 2000), maxDimension: 1000))
        let image = try #require(UIImage(data: data))
        #expect(image.size.width * image.scale == 1000)
        #expect(image.size.height * image.scale == 500)
    }

    @Test func doesNotUpscaleSmallImages() throws {
        let data = try #require(ImageDownscaler.jpegData(from: pngData(width: 300, height: 200), maxDimension: 1000))
        let image = try #require(UIImage(data: data))
        #expect(image.size.width * image.scale == 300)
    }

    @Test func returnsNilForGarbage() {
        #expect(ImageDownscaler.jpegData(from: Data("not an image".utf8), maxDimension: 1000) == nil)
    }
}

@Suite("Capsule")
struct CapsuleModelTests {
    @Test func persistsAndRoundTripsUnlockCondition() throws {
        let container = try ModelContainer(
            for: Capsule.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        let context = container.mainContext
        let capsule = Capsule(
            photoData: Data([1, 2, 3]), note: "Hi future me",
            coordinate: CLLocationCoordinate2D(latitude: 39.95, longitude: -75.19),
            createdAt: .now, unlockCondition: .nextVisit, unlockDate: nil)
        context.insert(capsule)
        try context.save()

        let fetched = try context.fetch(FetchDescriptor<Capsule>())
        #expect(fetched.count == 1)
        #expect(fetched[0].unlockCondition == .nextVisit)
        #expect(fetched[0].isOpened == false)
        #expect(fetched[0].newPhotoData == nil)
        #expect(fetched[0].coordinate.latitude == 39.95)
    }

    @Test func titleUsesFirstNonEmptyLineOfNote() {
        let capsule = Capsule(
            photoData: Data(), note: "\n  Summer on the Schuylkill  \nmore text",
            coordinate: CLLocationCoordinate2D(latitude: 0, longitude: 0),
            createdAt: .now, unlockCondition: .date, unlockDate: .now)
        #expect(capsule.title == "Summer on the Schuylkill")
    }

    @Test func titleFallsBackWhenNoteIsBlank() {
        let capsule = Capsule(
            photoData: Data(), note: "   ",
            coordinate: CLLocationCoordinate2D(latitude: 0, longitude: 0),
            createdAt: .now, unlockCondition: .date, unlockDate: .now)
        #expect(capsule.title == "Untitled capsule")
    }

    @Test func openMarksOpenedWithTimestamp() {
        let capsule = Capsule(
            photoData: Data(), note: "",
            coordinate: CLLocationCoordinate2D(latitude: 0, longitude: 0),
            createdAt: .distantPast, unlockCondition: .date, unlockDate: .distantPast)
        let when = Date(timeIntervalSince1970: 1_900_000_000)
        capsule.open(at: when)
        #expect(capsule.isOpened)
        #expect(capsule.openedAt == when)
    }
}

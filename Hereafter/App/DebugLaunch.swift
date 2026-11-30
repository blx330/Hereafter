#if DEBUG
import CoreLocation
import Foundation
import SwiftData
import UIKit

/// UI-test scaffolding, compiled into Debug builds only. `-uiTesting` swaps in an in-memory store with one
/// sealed capsule whose date condition is already met, and parks the debug location 300 m away from it
/// (or 10 m away with `-uiTestingNearby`, so the capsule can be opened).
enum DebugLaunch {
    static let sampleCoordinate = CLLocationCoordinate2D(latitude: 39.9522, longitude: -75.1932)

    static var isUITesting: Bool { ProcessInfo.processInfo.arguments.contains("-uiTesting") }
    private static var startsNearby: Bool { ProcessInfo.processInfo.arguments.contains("-uiTestingNearby") }

    static func makeSeededContainer(location: LocationService, clock: ClockService) throws -> ModelContainer {
        let container = try ModelContainer(
            for: Capsule.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        let capsule = Capsule(
            photoData: samplePhoto(),
            note: "UI test capsule\nDear future me, hope the bench is still there.",
            coordinate: sampleCoordinate,
            createdAt: clock.now.addingTimeInterval(-86_400 * 30),
            unlockCondition: .date,
            unlockDate: clock.now.addingTimeInterval(-86_400))
        container.mainContext.insert(capsule)
        try container.mainContext.save()
        location.overrideCoordinate = CLLocationCoordinate2D(
            latitude: sampleCoordinate.latitude + (startsNearby ? 10.0 : 300.0) / 111_000, longitude: sampleCoordinate.longitude)
        return container
    }

    private static func samplePhoto() -> Data {
        let size = CGSize(width: 600, height: 400)
        let image = UIGraphicsImageRenderer(size: size).image { ctx in
            let colors = [UIColor.systemOrange.cgColor, UIColor.systemPurple.cgColor] as CFArray
            if let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: nil) {
                ctx.cgContext.drawLinearGradient(
                    gradient, start: .zero, end: CGPoint(x: size.width, y: size.height), options: [])
            }
            UIColor.white.setFill()
            ctx.fill(CGRect(x: 250, y: 150, width: 100, height: 100))
        }
        return image.jpegData(compressionQuality: 0.8) ?? Data()
    }
}
#endif

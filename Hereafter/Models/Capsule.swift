import CoreLocation
import Foundation
import SwiftData

/// A photo + note buried at a place. Note: this shadows SwiftUI's `Capsule` shape inside the module;
/// use `SwiftUI.Capsule()` when the shape is meant.
@Model
final class Capsule {
    var id: UUID = UUID()
    @Attribute(.externalStorage) var photoData: Data
    var note: String
    var latitude: Double
    var longitude: Double
    var createdAt: Date
    /// Stored as a raw string so SwiftData schema stays simple and predicate-friendly.
    private var unlockConditionRaw: String
    var unlockDate: Date?
    var isOpened: Bool = false
    var openedAt: Date?
    @Attribute(.externalStorage) var newPhotoData: Data?

    init(
        photoData: Data,
        note: String,
        coordinate: CLLocationCoordinate2D,
        createdAt: Date,
        unlockCondition: UnlockCondition,
        unlockDate: Date?
    ) {
        self.photoData = photoData
        self.note = note
        self.latitude = coordinate.latitude
        self.longitude = coordinate.longitude
        self.createdAt = createdAt
        self.unlockConditionRaw = unlockCondition.rawValue
        self.unlockDate = unlockDate
    }

    var unlockCondition: UnlockCondition {
        get { UnlockCondition(rawValue: unlockConditionRaw) ?? .date }
        set { unlockConditionRaw = newValue.rawValue }
    }

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }

    /// First non-empty line of the note, so the user never has to type a separate title.
    var title: String {
        note.split(whereSeparator: \.isNewline)
            .lazy
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .first { !$0.isEmpty } ?? "Untitled capsule"
    }

    func open(at date: Date) {
        isOpened = true
        openedAt = date
    }
}

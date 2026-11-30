import Foundation
import Observation
import SwiftData
import UIKit

@Observable
final class CreateCapsuleViewModel {
    var note = ""
    var condition: UnlockCondition = .date
    var unlockDate: Date
    private(set) var photoData: Data?
    private(set) var previewImage: UIImage?
    private(set) var isLoadingPhoto = false
    var errorMessage: String?

    @ObservationIgnored let location: LocationService
    @ObservationIgnored let clock: ClockService
    /// Guards against an older, slower photo load overwriting a newer pick.
    @ObservationIgnored private var loadGeneration = 0

    init(location: LocationService, clock: ClockService) {
        self.location = location
        self.clock = clock
        self.unlockDate = Calendar.current.date(byAdding: .month, value: 1, to: clock.now) ?? clock.now
    }

    var validationMessage: String? {
        if photoData == nil { return "Choose a photo to bury." }
        if location.currentLocation == nil { return "Waiting for your location…" }
        if condition == .date && unlockDate <= clock.now { return "Pick an unlock date in the future." }
        return nil
    }

    var canSave: Bool { validationMessage == nil && !isLoadingPhoto }

    /// Downscales off the main actor, then publishes the result if it's still the latest pick.
    func setPhoto(rawData: Data) async {
        loadGeneration += 1
        let generation = loadGeneration
        isLoadingPhoto = true
        errorMessage = nil

        let processed = await Task.detached(priority: .userInitiated) {
            ImageDownscaler.jpegData(from: rawData)
        }.value

        guard generation == loadGeneration else { return }
        isLoadingPhoto = false
        guard let processed, let image = UIImage(data: processed) else {
            errorMessage = "That photo couldn't be read. Try another one."
            return
        }
        photoData = processed
        previewImage = image
    }

    func photoLoadFailed() {
        isLoadingPhoto = false
        errorMessage = "That photo couldn't be loaded. If it's in iCloud, check your connection."
    }

    func beginPhotoLoad() {
        isLoadingPhoto = true
        errorMessage = nil
    }

    @discardableResult
    func save(in context: ModelContext) -> Bool {
        guard canSave, let photoData, let here = location.currentLocation else { return false }
        let capsule = Capsule(
            photoData: photoData,
            note: note.trimmingCharacters(in: .whitespacesAndNewlines),
            coordinate: here.coordinate,
            createdAt: clock.now,
            unlockCondition: condition,
            unlockDate: condition == .date ? unlockDate : nil
        )
        context.insert(capsule)
        do {
            try context.save()
            return true
        } catch {
            context.delete(capsule)
            errorMessage = "Couldn't save the capsule: \(error.localizedDescription)"
            return false
        }
    }
}

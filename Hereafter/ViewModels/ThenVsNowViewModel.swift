import Foundation
import Observation
import SwiftData
import UIKit

@Observable
final class ThenVsNowViewModel {
    let capsule: Capsule
    /// Both images are decoded once here, never in `body` (drags re-render at 60+ fps).
    let thenImage: UIImage?
    private(set) var nowImage: UIImage?
    /// 0 = all NOW, 1 = all THEN. Sizes the mask over the THEN photo.
    var split: Double = 0.5
    private(set) var isLoadingPhoto = false
    var errorMessage: String?
    @ObservationIgnored private let timeZone: TimeZone
    @ObservationIgnored private let locale: Locale

    init(capsule: Capsule, timeZone: TimeZone = .current, locale: Locale = .current) {
        self.capsule = capsule
        self.timeZone = timeZone
        self.locale = locale
        self.thenImage = UIImage(data: capsule.photoData)
        self.nowImage = capsule.newPhotoData.flatMap(UIImage.init(data:))
    }

    var dateRangeText: String {
        var style = Date.FormatStyle.dateTime.month(.abbreviated).year()
        style.timeZone = timeZone
        style.locale = locale
        let end = capsule.openedAt ?? capsule.createdAt
        return "\(capsule.createdAt.formatted(style)) → \(end.formatted(style))"
    }

    func drag(toX x: Double, width: Double) {
        guard width > 0, x.isFinite else { return }
        split = min(max(x / width, 0), 1)
    }

    func photoLoadFailed() {
        isLoadingPhoto = false
        errorMessage = "That photo couldn't be loaded. If it's in iCloud, check your connection."
    }

    func beginPhotoLoad() {
        isLoadingPhoto = true
        errorMessage = nil
    }

    func setNewPhoto(rawData: Data, in context: ModelContext) async {
        beginPhotoLoad()
        let processed = await Task.detached(priority: .userInitiated) {
            ImageDownscaler.jpegData(from: rawData)
        }.value
        isLoadingPhoto = false

        guard let processed, let image = UIImage(data: processed) else {
            errorMessage = "That photo couldn't be read. Try another one."
            return
        }
        capsule.newPhotoData = processed
        do {
            try context.save()
            nowImage = image
            split = 0.5
        } catch {
            context.rollback()
            errorMessage = "Couldn't save the new photo: \(error.localizedDescription)"
        }
    }
}

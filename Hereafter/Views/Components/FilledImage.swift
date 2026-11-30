import SwiftUI

/// Aspect-fills a photo into whatever frame the parent gives it, without letting the image's own size
/// leak into layout (a bare `.scaledToFill()` widens its container past the screen).
struct FilledImage: View {
    let image: UIImage?

    var body: some View {
        Color.clear
            .overlay {
                if let image {
                    Image(uiImage: image).resizable().scaledToFill()
                } else {
                    Rectangle().fill(.quaternary)
                }
            }
            .clipped()
    }
}

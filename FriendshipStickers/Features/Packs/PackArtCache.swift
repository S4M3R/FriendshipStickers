import SwiftData
import SwiftUI
import UIKit

/// Rasterizes the static pack wrapper art once per pack (and size) so list tiles are a single
/// bitmap instead of a live SwiftUI tree (gradients, blend modes, 72 crimp ridges) or a SceneKit view.
@MainActor
enum PackArtCache {
    private static var images: [String: UIImage] = [:]

    static func image(for pack: Pack, width: CGFloat, scale: CGFloat) -> UIImage? {
        let key = "\(pack.persistentModelID.hashValue)-\(pack.stickers.count)-\(Int(width))"
        if let cached = images[key] { return cached }
        let renderer = ImageRenderer(content:
            MiniPackView(pack: pack, width: width, showsShadow: false)
                .fontDesign(.rounded))
        renderer.scale = scale
        renderer.isOpaque = false
        guard let image = renderer.uiImage else { return nil }
        images[key] = image
        return image
    }
}

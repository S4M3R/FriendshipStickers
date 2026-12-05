import UIKit

/// Decodes sticker PNG data once and caches the UIImage (keyed by id + byte count so a
/// re-styled image invalidates the entry).
enum StickerImageCache {
    private static let cache = NSCache<NSString, UIImage>()

    static func image(for sticker: Sticker) -> UIImage? {
        guard let data = sticker.imageData else { return nil }
        let key = "\(sticker.id.uuidString)-\(data.count)" as NSString
        if let hit = cache.object(forKey: key) { return hit }
        guard let img = UIImage(data: data) else { return nil }
        cache.setObject(img, forKey: key)
        return img
    }
}

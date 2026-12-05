import ImageIO
import UIKit

/// Decodes sticker PNG data once per display-size bucket and caches the decoded UIImage
/// (keyed by id + byte count so a re-styled image invalidates the entry).
///
/// Stickers are stored as full-size PNGs (up to ~2k px). Drawing those directly makes SwiftUI
/// upload and sample a multi-megabyte texture for every 140pt grid cell, mask and shadow, and
/// `UIImage(data:)` defers the decode to the first draw on the main thread. Here we downsample
/// with ImageIO to the pixel size actually needed and force the decode up front.
enum StickerImageCache {
    private static let cache: NSCache<NSString, UIImage> = {
        let c = NSCache<NSString, UIImage>()
        c.totalCostLimit = 96 * 1024 * 1024 // decoded bytes
        return c
    }()

    /// - Parameter pointSize: the size the sticker is drawn at; nil = full resolution.
    static func image(for sticker: Sticker, pointSize: CGFloat? = nil) -> UIImage? {
        guard let data = sticker.imageData else { return nil }
        let maxPixels = pointSize.map(bucket(forPoints:))
        let key = "\(sticker.id.uuidString)-\(data.count)-\(maxPixels ?? 0)" as NSString
        if let hit = cache.object(forKey: key) { return hit }
        guard let img = decode(data, maxPixels: maxPixels) else { return nil }
        let cost = Int(img.size.width * img.scale * img.size.height * img.scale * 4)
        cache.setObject(img, forKey: key, cost: cost)
        return img
    }

    /// Few buckets so different sizes of the same sticker share decodes.
    private static func bucket(forPoints points: CGFloat) -> Int {
        let needed = points * 3 // @3x devices
        for b in [256, 512, 1024] where CGFloat(b) >= needed { return b }
        return 2048
    }

    private static func decode(_ data: Data, maxPixels: Int?) -> UIImage? {
        guard let source = CGImageSourceCreateWithData(data as CFData, [kCGImageSourceShouldCache: false] as CFDictionary)
        else { return UIImage(data: data) }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true, // decode now, not on first draw
            kCGImageSourceThumbnailMaxPixelSize: maxPixels ?? 4096,
        ]
        guard let cg = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
        else { return UIImage(data: data) }
        return UIImage(cgImage: cg)
    }
}

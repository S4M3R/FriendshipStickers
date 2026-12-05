import UIKit

/// Renders a sticker image aspect-fit into a square transparent canvas.
enum StickerRaster {
    /// Non-premultiplied RGBA bytes, top row first.
    static func rgba(_ image: UIImage, side: Int, margin: CGFloat) -> [UInt8]? {
        var pixels = [UInt8](repeating: 0, count: side * side * 4)
        let ok = pixels.withUnsafeMutableBytes { raw -> Bool in
            guard let ctx = CGContext(data: raw.baseAddress, width: side, height: side, bitsPerComponent: 8,
                                      bytesPerRow: side * 4, space: CGColorSpaceCreateDeviceRGB(),
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return false }
            ctx.translateBy(x: 0, y: CGFloat(side))
            ctx.scaleBy(x: 1, y: -1)
            UIGraphicsPushContext(ctx)
            image.draw(in: fitRect(image.size, side: CGFloat(side), margin: margin))
            UIGraphicsPopContext()
            return true
        }
        guard ok else { return nil }
        // Undo premultiplication.
        for i in stride(from: 0, to: pixels.count, by: 4) {
            let a = Int(pixels[i + 3])
            guard a > 0 && a < 255 else { continue }
            for c in 0..<3 { pixels[i + c] = UInt8(min(255, Int(pixels[i + c]) * 255 / a)) }
        }
        return pixels
    }

    static func png(_ image: UIImage, side: CGFloat, margin: CGFloat) -> Data? {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = false
        return UIGraphicsImageRenderer(size: CGSize(width: side, height: side), format: format).pngData { _ in
            image.draw(in: fitRect(image.size, side: side, margin: margin))
        }
    }

    private static func fitRect(_ size: CGSize, side: CGFloat, margin: CGFloat) -> CGRect {
        let box = side - margin * 2
        guard size.width > 0, size.height > 0 else { return CGRect(x: margin, y: margin, width: box, height: box) }
        let scale = min(box / size.width, box / size.height)
        let w = size.width * scale, h = size.height * scale
        return CGRect(x: (side - w) / 2, y: (side - h) / 2, width: w, height: h)
    }
}

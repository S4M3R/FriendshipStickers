import SwiftUI
import UIKit

/// Draws round profile avatars in code (emoji or initial on a pastel gradient), and
/// downscales picked photos to small square avatar data.
enum AvatarRenderer {
    private static var cache: [String: UIImage] = [:]

    /// Pink initial avatar, the first-run default for the user's profile.
    static func initial(_ name: String) -> UIImage {
        let letter = name.trimmingCharacters(in: .whitespaces).first.map { String($0).uppercased() } ?? "?"
        return render(key: "i-\(letter)", text: letter, isEmoji: false,
                      colors: [UIColor(Theme.pink), UIColor(Theme.pinkDeep)])
    }

    /// Emoji on a gradient circle, used for the fake friends.
    static func emoji(_ emoji: String, palette index: Int) -> UIImage {
        let holo = Theme.holoColors.map { UIColor($0) }
        let a = holo[index % holo.count], b = holo[(index + 1) % holo.count]
        return render(key: "e-\(emoji)-\(index)", text: emoji, isEmoji: true, colors: [a, b])
    }

    private static func render(key: String, text: String, isEmoji: Bool, colors: [UIColor]) -> UIImage {
        if let hit = cache[key] { return hit }
        let size: CGFloat = 256
        let format = UIGraphicsImageRendererFormat()
        format.opaque = false
        format.scale = 1
        let image = UIGraphicsImageRenderer(size: CGSize(width: size, height: size), format: format).image { ctx in
            let rect = CGRect(x: 0, y: 0, width: size, height: size)
            let cg = ctx.cgContext
            cg.addEllipse(in: rect)
            cg.clip()
            let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                      colors: colors.map(\.cgColor) as CFArray, locations: [0, 1])!
            cg.drawLinearGradient(gradient, start: .zero, end: CGPoint(x: size, y: size), options: [])
            let font: UIFont = isEmoji
                ? .systemFont(ofSize: size * 0.52)
                : UIFont.systemFont(ofSize: size * 0.5, weight: .heavy).rounded
            let str = NSAttributedString(string: text, attributes: [
                .font: font, .foregroundColor: UIColor(Theme.pinkInk),
            ])
            let s = str.size()
            str.draw(at: CGPoint(x: (size - s.width) / 2, y: (size - s.height) / 2))
        }
        cache[key] = image
        return image
    }

    /// Center-crops to a square and downscales to `side` px, JPEG-encoded (small enough for SwiftData).
    static func avatarData(from image: UIImage, side: CGFloat = 512) -> Data? {
        let w = image.size.width, h = image.size.height
        guard w > 0, h > 0 else { return nil }
        let crop = min(w, h)
        let scale = side / crop
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let out = UIGraphicsImageRenderer(size: CGSize(width: side, height: side), format: format).image { _ in
            image.draw(in: CGRect(x: -(w - crop) / 2 * scale, y: -(h - crop) / 2 * scale,
                                  width: w * scale, height: h * scale))
        }
        return out.jpegData(compressionQuality: 0.85)
    }
}

private extension UIFont {
    var rounded: UIFont {
        guard let d = fontDescriptor.withDesign(.rounded) else { return self }
        return UIFont(descriptor: d, size: pointSize)
    }
}

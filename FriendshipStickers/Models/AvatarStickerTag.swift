import UIKit

/// Remembers which decoded avatar images are stickerized (die-cut PNG) so `PersonAvatarView`
/// can render them as stickers instead of circle-cropping them, without every call site
/// having to pass a flag. Identity-based, weak: tagged images drop out when released.
enum AvatarStickerTag {
    private static let lock = NSLock()
    private static let images = NSHashTable<UIImage>(options: [.weakMemory, .objectPointerPersonality])

    static func mark(_ image: UIImage) {
        lock.lock(); defer { lock.unlock() }
        images.add(image)
    }

    static func isSticker(_ image: UIImage) -> Bool {
        lock.lock(); defer { lock.unlock() }
        return images.contains(image)
    }
}

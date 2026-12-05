import Foundation
import SwiftData
import UIKit

/// A person whose stickers you collect: one of your (fake) friends, or you (`isMe`).
/// New model, added alongside `Sticker`/`Pack`; stickers link to it via `Sticker.creatorID`
/// (and the legacy `createdBy` name still works).
@Model
final class Friend {
    @Attribute(.unique) var id: UUID
    var name: String
    /// Downscaled square JPEG/PNG. Nil = generated initial avatar.
    @Attribute(.externalStorage) var avatarData: Data?
    var isMe: Bool = false
    /// True when `avatarData` is a stickerized (transparent PNG, die-cut) profile picture.
    var avatarIsSticker: Bool = false
    /// The plain photo behind a stickerized avatar, kept so the user can revert or restyle.
    @Attribute(.externalStorage) var originalAvatarData: Data? = nil
    var createdAt: Date = Date.now

    init(name: String, avatarData: Data? = nil, isMe: Bool = false) {
        self.id = UUID()
        self.name = name
        self.avatarData = avatarData
        self.isMe = isMe
        self.createdAt = .now
    }

    /// Always an image: the stored photo, or a pink initial avatar. Decoded once and cached.
    var avatarImage: UIImage {
        guard let data = avatarData else { return AvatarRenderer.initial(name) }
        let key = "\(id.uuidString)-\(data.count)-\(avatarIsSticker)" as NSString
        if let hit = Self.cache.object(forKey: key) { return hit }
        guard let image = UIImage(data: data) else { return AvatarRenderer.initial(name) }
        if avatarIsSticker { AvatarStickerTag.mark(image) }
        Self.cache.setObject(image, forKey: key)
        return image
    }

    private static let cache = NSCache<NSString, UIImage>()
}

import Foundation
import SwiftData
import UIKit

@Model
final class Pack {
    @Attribute(.unique) var id: UUID
    var title: String
    /// Friend who "sent" this pack.
    var fromFriend: String
    var opened: Bool
    var createdAt: Date
    /// True for packs the user made to collect their own stickers (never an openable gift).
    /// Defaulted so existing stores migrate without data loss.
    var isMine: Bool = false
    /// Image printed on the front of the wrapper (a sticker of the sender).
    @Attribute(.externalStorage) var coverImageData: Data?
    @Relationship(deleteRule: .cascade, inverse: \Sticker.pack) var stickers: [Sticker]

    init(title: String, fromFriend: String, stickers: [Sticker] = [], opened: Bool = false,
         coverImageData: Data? = nil, isMine: Bool = false) {
        self.id = UUID()
        self.title = title
        self.fromFriend = fromFriend
        self.opened = opened
        self.createdAt = .now
        self.stickers = stickers
        self.coverImageData = coverImageData
        self.isMine = isMine
    }

    /// Always an image. The user's own packs show the first sticker they made for it (stored as the
    /// cover when the pack is created; else the pack's oldest sticker). Packs dealt from "Mine" show
    /// the profile picture. Otherwise the stored cover, or the sender's generated avatar.
    /// Decoded once and cached (views read this on every body pass).
    var coverImage: UIImage? {
        var stored = coverImageData
        if isMine {
            if stored == nil { stored = stickers.min(by: { $0.createdAt < $1.createdAt })?.imageData }
            if stored == nil { return People.shared.meAvatar }
        } else if fromFriend == "You" {
            return People.shared.meAvatar
        }
        guard let data = stored else { return FriendAvatar.image(for: fromFriend) }
        let key = "\(id.uuidString)-\(data.count)" as NSString
        if let hit = Self.coverCache.object(forKey: key) { return hit }
        guard let image = UIImage(data: data) else { return FriendAvatar.image(for: fromFriend) }
        Self.coverCache.setObject(image, forKey: key)
        return image
    }

    private static let coverCache = NSCache<NSString, UIImage>()

    /// Every pack opens to exactly this many stickers.
    static let size = 3

    /// Stickers ordered for reveal: rarest last.
    var revealOrder: [Sticker] { stickers.sorted { $0.rarity < $1.rarity } }
}

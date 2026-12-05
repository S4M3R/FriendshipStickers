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
    /// Image printed on the front of the wrapper (a sticker of the sender).
    @Attribute(.externalStorage) var coverImageData: Data?
    @Relationship(deleteRule: .cascade, inverse: \Sticker.pack) var stickers: [Sticker]

    init(title: String, fromFriend: String, stickers: [Sticker] = [], opened: Bool = false,
         coverImageData: Data? = nil) {
        self.id = UUID()
        self.title = title
        self.fromFriend = fromFriend
        self.opened = opened
        self.createdAt = .now
        self.stickers = stickers
        self.coverImageData = coverImageData
    }

    /// Always an image: the stored cover, or the sender's generated avatar.
    var coverImage: UIImage? {
        coverImageData.flatMap(UIImage.init(data:)) ?? FriendAvatar.image(for: fromFriend)
    }

    /// Stickers ordered for reveal: rarest last.
    var revealOrder: [Sticker] { stickers.sorted { $0.rarity < $1.rarity } }
}

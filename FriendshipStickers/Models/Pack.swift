import Foundation
import SwiftData

@Model
final class Pack {
    @Attribute(.unique) var id: UUID
    var title: String
    /// Friend who "sent" this pack.
    var fromFriend: String
    var opened: Bool
    var createdAt: Date
    @Relationship(deleteRule: .cascade, inverse: \Sticker.pack) var stickers: [Sticker]

    init(title: String, fromFriend: String, stickers: [Sticker] = [], opened: Bool = false) {
        self.id = UUID()
        self.title = title
        self.fromFriend = fromFriend
        self.opened = opened
        self.createdAt = .now
        self.stickers = stickers
    }

    /// Stickers ordered for reveal: rarest last.
    var revealOrder: [Sticker] { stickers.sorted { $0.rarity < $1.rarity } }
}

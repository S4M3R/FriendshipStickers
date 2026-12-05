import Foundation

/// One sticker you could give away in a trade (one row per collectible, newest copy).
struct TradeOffer: Identifiable {
    let sticker: Sticker
    let copies: Int
    let friendHas: Bool
    var id: UUID { sticker.collectibleKey }
    var isSpare: Bool { copies >= 2 }

    /// Prefer your spares (ones the friend lacks first); with no spares, any sticker the friend lacks.
    static func offers(from mine: [Sticker], for original: Sticker, partner: UUID,
                       inventory: FriendInventory) -> [TradeOffer] {
        let tradeable = mine.filter {
            $0.inBook && !$0.isOwnOriginal && $0.collectibleKey != original.id && $0.creatorID != partner
        }
        let all = Dictionary(grouping: tradeable, by: \.collectibleKey).compactMap { key, copies -> TradeOffer? in
            guard let newest = copies.max(by: { $0.createdAt < $1.createdAt }) else { return nil }
            return TradeOffer(sticker: newest, copies: copies.count,
                              friendHas: inventory.count(friend: partner, key: key) > 0)
        }
        let order: (TradeOffer, TradeOffer) -> Bool = {
            if $0.friendHas != $1.friendHas { return !$0.friendHas }
            if $0.sticker.rarity != $1.sticker.rarity { return $0.sticker.rarity < $1.sticker.rarity }
            return $0.sticker.name < $1.sticker.name
        }
        let spares = all.filter(\.isSpare).sorted(by: order)
        return spares.isEmpty ? all.filter { !$0.friendHas }.sorted(by: order) : spares
    }
}

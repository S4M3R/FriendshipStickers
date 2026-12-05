import Foundation
import SwiftData

/// Applies a (fake, instant) trade: you get a new copy of their sticker, your copy goes to them.
enum TradeExecutor {
    @discardableResult
    static func trade(give mine: Sticker, for original: Sticker, with partner: UUID,
                      in context: ModelContext) -> Sticker {
        let copy = Sticker(kind: original.kind, imageData: original.imageData, name: original.name,
                           flavor: original.flavor, story: original.story, stats: original.stats,
                           rarity: original.rarity, createdBy: original.createdBy, inBook: true)
        copy.sourceID = original.id
        copy.creatorID = original.creatorID
        context.insert(copy)
        let givenKey = mine.collectibleKey
        context.delete(mine)
        try? context.save()
        FriendInventory.shared.recordTrade(friend: partner, gave: givenKey, received: original.id)
        return copy
    }
}

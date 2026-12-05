import Foundation
import SwiftData

/// Demo helper: deals a brand-new pack by cloning random stickers already in the DB.
/// Clones are new `Sticker` rows (inBook = false), so the demo never runs dry.
enum PackDealer {
    static let friends = ["Maria", "Sam", "Juno", "Leo", "Fede", "Cami", "Nico", "Pau"]

    @discardableResult
    static func dealNewPack(in context: ModelContext, size: Int = 3) -> Pack {
        let all = (try? context.fetch(FetchDescriptor<Sticker>())) ?? []
        let friend = friends.randomElement() ?? "Maria"

        var picks: [Sticker] = []
        if let rare = all.filter({ $0.rarity >= .rare }).randomElement() {
            picks.append(rare)
        }
        let rest = all.filter { s in !picks.contains(where: { $0.id == s.id }) }.shuffled()
        picks.append(contentsOf: rest.prefix(size - picks.count))
        // Not enough distinct stickers: allow repeats.
        while picks.count < size, let any = all.randomElement() { picks.append(any) }

        var clones: [Sticker] = picks.map { clone($0, by: friend) }
        if clones.isEmpty { clones = fallbackStickers(by: friend) }
        // Guarantee at least one rare+.
        if !clones.contains(where: { $0.rarity >= .rare }), let first = clones.first {
            first.rarity = .rare
        }

        clones.forEach { context.insert($0) }
        let pack = Pack(title: "\(friend)'s Pack", fromFriend: friend, stickers: clones,
                        coverImageData: FriendAvatar.imageData(for: friend))
        context.insert(pack)
        try? context.save()
        return pack
    }

    private static func clone(_ s: Sticker, by friend: String) -> Sticker {
        Sticker(kind: s.kind, imageData: s.imageData, name: s.name, flavor: s.flavor, story: s.story,
                stats: s.stats, rarity: s.rarity, createdBy: friend, inBook: false)
    }

    /// Only used if the DB has no stickers at all.
    private static func fallbackStickers(by friend: String) -> [Sticker] {
        [
            ("🍓", "Berry Bestie", "Shares the last strawberry. Always.", Rarity.holo),
            ("🛼", "Roller Rae", "Late to everything, but on wheels.", .common),
            ("🌈", "Rainbow Diner", "Pancakes stacked like a skyline.", .rare),
        ].map { emoji, name, flavor, rarity in
            Sticker(kind: .friend, imageData: SeedData.emojiSticker(emoji), name: name, flavor: flavor,
                    story: flavor, stats: [StickerStat(name: "Chaos", value: Int.random(in: 3...10)),
                                           StickerStat(name: "Loyalty", value: Int.random(in: 5...10))],
                    rarity: rarity, createdBy: friend, inBook: false)
        }
    }
}

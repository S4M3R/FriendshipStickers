import SwiftData
import UIKit

/// Seeds the user's profile, fake friends with their sticker collections, and (first launch)
/// starter stickers + a few friend packs. Safe on existing installs: never wipes data.
enum SeedData {
    static func seedIfNeeded(_ context: ModelContext) {
        let packCount = (try? context.fetchCount(FetchDescriptor<Pack>())) ?? 0
        let friendCount = (try? context.fetchCount(FetchDescriptor<Friend>())) ?? 0
        let firstLaunch = packCount == 0 && friendCount == 0

        ensureMe(context)
        if friendCount == 0 {
            let friends = seedFriends(context)
            linkLegacyStickers(context)
            if firstLaunch {
                for s in [
                    make(.friend, "🦄", "Captain Brunch", "Never met a mimosa she didn't toast.", [("Chaos", 7), ("Loyalty", 9), ("Brunch", 10)], .rare, by: "You"),
                    make(.place, "☕️", "The Pink Bean", "Latte art so good it has a fan club.", [("Coziness", 9), ("Hidden-ness", 6), ("Vibes", 8)], .common, by: "You"),
                ] { context.insert(s) }
            }
            // Packs waiting to open: the classic three on a fresh install, the newcomers otherwise.
            let welcome = firstLaunch ? ["Maria", "Sam", "Juno"] : ["Leo", "Cami", "Nico"]
            for friend in friends where welcome.contains(friend.name) {
                PackDealer.deal(from: friend, in: context, saving: false)
            }
        }
        try? context.save()
    }

    /// The user's own profile row (default: "You" with a pink initial avatar).
    @discardableResult
    static func ensureMe(_ context: ModelContext) -> Friend {
        let fetch = FetchDescriptor<Friend>(predicate: #Predicate { $0.isMe })
        if let me = try? context.fetch(fetch).first { return me }
        let me = Friend(name: "You", isMe: true)
        context.insert(me)
        return me
    }

    private static func seedFriends(_ context: ModelContext) -> [Friend] {
        FriendRoster.all.enumerated().map { index, entry in
            let friend = Friend(name: entry.name,
                                avatarData: AvatarRenderer.emoji(entry.emoji, palette: index).pngData())
            context.insert(friend)
            for item in entry.items {
                let s = make(item.kind, item.emoji, item.name, item.flavor, item.stats, item.rarity, by: entry.name)
                s.inBook = false
                s.isCatalog = true
                s.creatorID = friend.id
                context.insert(s)
            }
            return friend
        }
    }

    /// Existing installs: point old friend stickers (seeded/dealt before catalogs existed) at the
    /// catalog original with the same name, so they count toward collection progress once.
    private static func linkLegacyStickers(_ context: ModelContext) {
        guard let all = try? context.fetch(FetchDescriptor<Sticker>()) else { return }
        var originals: [String: Sticker] = [:]
        for s in all where s.isOwnOriginal { originals[s.name] = s }
        for s in all where s.isCatalog { originals[s.name] = s } // friend catalog wins
        for s in all where !s.isCatalog && s.sourceID == nil && s.createdBy != "You" {
            guard let original = originals[s.name] else { continue }
            s.sourceID = original.id
            s.creatorID = s.creatorID ?? original.creatorID
        }
    }

    private static func make(_ kind: StickerKind, _ emoji: String, _ name: String, _ flavor: String,
                             _ stats: [(String, Int)], _ rarity: Rarity, by: String) -> Sticker {
        Sticker(kind: kind, imageData: emojiSticker(emoji), name: name, flavor: flavor, story: flavor,
                stats: stats.map { StickerStat(name: $0.0, value: $0.1) }, rarity: rarity, createdBy: by)
    }

    /// Renders an emoji as a die-cut style sticker image (white blob + emoji), transparent bg.
    static func emojiSticker(_ emoji: String, size: CGFloat = 512) -> Data? {
        let format = UIGraphicsImageRendererFormat()
        format.opaque = false
        format.scale = 1
        let r = UIGraphicsImageRenderer(size: CGSize(width: size, height: size), format: format)
        let img = r.image { _ in
            let inset = size * 0.06
            let rect = CGRect(x: inset, y: inset, width: size - inset * 2, height: size - inset * 2)
            UIColor.white.setFill()
            UIBezierPath(ovalIn: rect).fill()
            UIColor(red: 1, green: 0.73, blue: 1, alpha: 1).setFill() // #FFBAFF
            UIBezierPath(ovalIn: rect.insetBy(dx: size * 0.04, dy: size * 0.04)).fill()
            let font = UIFont.systemFont(ofSize: size * 0.55)
            let str = NSAttributedString(string: emoji, attributes: [.font: font])
            let s = str.size()
            str.draw(at: CGPoint(x: (size - s.width) / 2, y: (size - s.height) / 2))
        }
        return img.pngData()
    }
}

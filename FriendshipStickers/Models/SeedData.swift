import SwiftData
import UIKit

/// Seeds the user's profile and the demo world: friends with real-looking sticker collections
/// (bundled `seed.json` + images), a partly filled Book and a few friend packs to open.
/// Bumping `version` wipes old data (keeping the user's own profile) and reseeds once.
/// Falls back to the old emoji roster if the bundled manifest is missing.
enum SeedData {
    static let version = 5
    private static let versionKey = "seedVersion"

    static func seedIfNeeded(_ context: ModelContext) {
        let friendCount = (try? context.fetchCount(FetchDescriptor<Friend>(predicate: #Predicate { !$0.isMe }))) ?? 0
        let stored = UserDefaults.standard.integer(forKey: versionKey)
        if stored < version || friendCount == 0, let manifest = SeedManifest.load() {
            reset(context, with: manifest)
            UserDefaults.standard.set(version, forKey: versionKey)
            return
        }
        ensureMe(context)
        if friendCount == 0 { // no bundled manifest: old emoji roster
            let friends = seedFriends(context)
            for friend in friends.prefix(3) { PackDealer.deal(from: friend, in: context, saving: false) }
        }
        try? context.save()
    }

    /// Wipes all stickers, packs and friends (keeps the user's own profile) and reseeds the demo.
    /// Used on a seed version bump and by the hidden "Reset demo data" action.
    static func resetDemo(context: ModelContext) {
        guard let manifest = SeedManifest.load() else { return }
        reset(context, with: manifest)
        UserDefaults.standard.set(version, forKey: versionKey)
    }

    private static func reset(_ context: ModelContext, with manifest: SeedManifest) {
        for pack in (try? context.fetch(FetchDescriptor<Pack>())) ?? [] { context.delete(pack) }
        for sticker in (try? context.fetch(FetchDescriptor<Sticker>())) ?? [] { context.delete(sticker) }
        for friend in (try? context.fetch(FetchDescriptor<Friend>())) ?? [] where !friend.isMe {
            context.delete(friend)
        }
        try? context.save()
        ensureMe(context)
        seed(manifest, in: context)
        try? context.save()
        People.shared.reload(from: context)
    }

    private static func seed(_ manifest: SeedManifest, in context: ModelContext) {
        let now = Date.now
        func ago(days: Double) -> Date { now.addingTimeInterval(-days * 86_400) }

        var friends: [String: Friend] = [:]
        var originals: [String: Sticker] = [:] // "friendKey/itemKey"
        for person in manifest.friends {
            let friend = Friend(name: person.name, avatarData: SeedManifest.imageData(person.avatar))
            friend.createdAt = ago(days: person.daysAgo)
            context.insert(friend)
            friends[person.key] = friend
            for item in person.stickers {
                let s = Sticker(kind: StickerKind(rawValue: item.kind) ?? .thing,
                                imageData: SeedManifest.imageData(item.file),
                                name: item.name, flavor: item.flavor, story: item.flavor,
                                stats: item.stats.map { StickerStat(name: $0.name, value: $0.value) },
                                rarity: Rarity(rawValue: item.rarity) ?? .common,
                                createdBy: person.name, createdAt: ago(days: item.daysAgo), inBook: false)
                s.isCatalog = true
                s.creatorID = friend.id
                context.insert(s)
                originals["\(person.key)/\(item.key)"] = s
            }
        }

        /// A copy of a friend's original, linked like `PackDealer` does.
        func copy(_ friendKey: String, _ itemKey: String, at date: Date, inBook: Bool) -> Sticker? {
            guard let o = originals["\(friendKey)/\(itemKey)"], let friend = friends[friendKey] else { return nil }
            let c = Sticker(kind: o.kind, imageData: o.imageData, name: o.name, flavor: o.flavor, story: o.story,
                            stats: o.stats, rarity: o.rarity, createdBy: friend.name, createdAt: date, inBook: inBook)
            c.sourceID = o.id
            c.creatorID = friend.id
            context.insert(c)
            return c
        }

        for entry in manifest.book {
            _ = copy(entry.friend, entry.sticker, at: ago(days: entry.daysAgo), inBook: true)
        }
        for entry in manifest.packs {
            guard let friend = friends[entry.friend] else { continue }
            let date = now.addingTimeInterval(-entry.hoursAgo * 3_600)
            // Bigger packs: the manifest's picks, topped up to 5 with more of that friend's stickers
            // (ones not already in the Book first).
            let inBook = Set(manifest.book.filter { $0.friend == entry.friend }.map(\.sticker))
            let allKeys = manifest.friends.first { $0.key == entry.friend }?.stickers.map(\.key) ?? []
            var keys = Array(entry.stickers.prefix(Pack.size))
            for k in allKeys.filter({ !inBook.contains($0) }) + allKeys where keys.count < Pack.size && !keys.contains(k) {
                keys.append(k)
            }
            let stickers = keys.compactMap { copy(entry.friend, $0, at: date, inBook: false) }
            let pack = Pack(title: "\(friend.name)'s Pack", fromFriend: friend.name, stickers: stickers,
                            coverImageData: friend.avatarData)
            pack.createdAt = date
            context.insert(pack)
        }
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

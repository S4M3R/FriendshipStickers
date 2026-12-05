import SwiftData
import UIKit

/// Seeds fake friends' packs + a few starter stickers on first launch.
enum SeedData {
    static func seedIfNeeded(_ context: ModelContext) {
        let count = (try? context.fetchCount(FetchDescriptor<Pack>())) ?? 0
        guard count == 0 else { return }

        // Starter stickers already in the book
        for s in [
            make(.friend, "🦄", "Captain Brunch", "Never met a mimosa she didn't toast.", [("Chaos", 7), ("Loyalty", 9), ("Brunch", 10)], .rare, by: "You"),
            make(.place, "☕️", "The Pink Bean", "Latte art so good it has a fan club.", [("Coziness", 9), ("Hidden-ness", 6), ("Vibes", 8)], .common, by: "You"),
        ] { context.insert(s) }

        let packs: [(String, String, [Sticker])] = [
            ("Maria's Pack", "Maria", [
                make(.friend, "🌶️", "Spicy Maria", "Orders the weirdest latte on the menu, every time.", [("Chaos", 9), ("Loyalty", 10), ("Taste", 3)], .legendary, by: "Maria"),
                make(.place, "🌮", "Taco Hideout", "No sign, no menu, best al pastor in town.", [("Coziness", 7), ("Hidden-ness", 10), ("Salsa", 9)], .holo, by: "Maria"),
                make(.friend, "😎", "Lazy Leo", "Has a nap scheduled for after his nap.", [("Chaos", 2), ("Loyalty", 8), ("Naps", 10)], .common, by: "Maria"),
            ]),
            ("Sam's Pack", "Sam", [
                make(.friend, "🎸", "Riff Sam", "Plays Wonderwall at every party. Every. Party.", [("Chaos", 6), ("Loyalty", 7), ("Volume", 10)], .rare, by: "Sam"),
                make(.place, "🌸", "Petal Park", "The bench under the cherry tree is always free at 7am.", [("Coziness", 8), ("Hidden-ness", 7), ("Bloom", 10)], .holo, by: "Sam"),
                make(.place, "🍕", "Slice Corner", "Open till 4am. Questionable. Perfect.", [("Coziness", 5), ("Hidden-ness", 3), ("Grease", 9)], .common, by: "Sam"),
            ]),
            ("Juno's Pack", "Juno", [
                make(.friend, "🪩", "Disco Juno", "First on the dance floor, last to leave.", [("Chaos", 8), ("Loyalty", 9), ("Moves", 10)], .legendary, by: "Juno"),
                make(.friend, "🐸", "Froggy Fede", "Knows a fun fact about every single amphibian.", [("Chaos", 4), ("Loyalty", 10), ("Trivia", 9)], .rare, by: "Juno"),
                make(.place, "📚", "Dusty Pages", "Secret reading room behind the poetry shelf.", [("Coziness", 10), ("Hidden-ness", 9), ("Quiet", 8)], .common, by: "Juno"),
            ]),
        ]
        for (title, friend, stickers) in packs {
            stickers.forEach { $0.inBook = false; context.insert($0) }
            context.insert(Pack(title: title, fromFriend: friend, stickers: stickers,
                                coverImageData: FriendAvatar.imageData(for: friend)))
        }
        try? context.save()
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

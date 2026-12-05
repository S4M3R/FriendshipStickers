import Foundation
import SwiftData
import UIKit

/// Seeds the Draki Pink Hackathon sponsors as a collectible friend: a catalog of six die-cut
/// logo stickers (real brand marks, bundled PNGs in Resources/Seed/Sponsors) plus two sealed
/// "Sponsors Pack"s that together complete the collection (6/6).
/// Idempotent: keyed on the Sponsors `Friend` row existing, so it re-seeds after any data reset.
enum SponsorSeed {
    static let friendName = "Draki Pink Sponsors"

    private struct Item {
        let file: String
        let name: String
        let flavor: String
        let stats: [(String, Int)]
        let rarity: Rarity
    }

    private static let items: [Item] = [
        Item(file: "sponsor_openai", name: "OpenAI Brainwave",
             flavor: "Thanks for the tokens! Every sticker's name, flavor line and stats was dreamed up right here.",
             stats: [("Brainpower", 10), ("Tokens", 9), ("Vibes", 8)], rarity: .legendary),
        Item(file: "sponsor_lingcode", name: "LingCode Curly Crew",
             flavor: "From a napkin idea to an iPhone app, curly braces doing all the heavy lifting.",
             stats: [("Shipping", 9), ("Curliness", 10), ("Builder Vibes", 8)], rarity: .holo),
        Item(file: "sponsor_runware", name: "Runware Pixel Rocket",
             flavor: "Thousands of models behind one API. It's the reason these stickers come out so glossy and pink.",
             stats: [("Speed", 10), ("Pixels", 9), ("Range", 8)], rarity: .rare),
        Item(file: "sponsor_contextdev", name: "Context.dev Know-It-All",
             flavor: "Searches the live web so every place sticker knows its story. It even fetched these logos!",
             stats: [("Recall", 9), ("Freshness", 8), ("Curiosity", 10)], rarity: .rare),
        Item(file: "sponsor_boat", name: "Boat Sandbox Sailor",
             flavor: "Spins up a cozy Ubuntu sandbox for your agents in a blink. All aboard!",
             stats: [("Uptime", 8), ("Forkiness", 9), ("Seaworthy", 7)], rarity: .common),
        Item(file: "sponsor_trustedrouter", name: "TrustedRouter Pathfinder",
             flavor: "One base URL, hundreds of models, and a route you can actually verify.",
             stats: [("Routes", 9), ("Trust", 10), ("Swap Speed", 8)], rarity: .common),
    ]

    /// The two welcome packs, split so opening both completes the collection.
    private static let packSplits: [[String]] = [
        ["sponsor_boat", "sponsor_runware", "sponsor_openai"],
        ["sponsor_trustedrouter", "sponsor_contextdev", "sponsor_lingcode"],
    ]

    static func seedIfNeeded(_ context: ModelContext) {
        let name = friendName
        let existing = (try? context.fetchCount(FetchDescriptor<Friend>(predicate: #Predicate { $0.name == name }))) ?? 0
        guard existing == 0 else { return }

        let friend = Friend(name: name, avatarData: png("sponsors_avatar"))
        friend.avatarIsSticker = friend.avatarData != nil
        context.insert(friend)

        var catalog: [String: Sticker] = [:]
        for item in items {
            let s = Sticker(kind: .thing, imageData: png(item.file), name: item.name, flavor: item.flavor,
                            story: item.flavor, stats: item.stats.map { StickerStat(name: $0.0, value: $0.1) },
                            rarity: item.rarity, createdBy: name, inBook: false)
            s.isCatalog = true
            s.creatorID = friend.id
            context.insert(s)
            catalog[item.file] = s
        }

        let cover = png("sponsors_pack_cover") ?? friend.avatarData
        for split in packSplits {
            let copies = split.compactMap { catalog[$0] }.map { s in
                let c = Sticker(kind: s.kind, imageData: s.imageData, name: s.name, flavor: s.flavor, story: s.story,
                                stats: s.stats, rarity: s.rarity, createdBy: name, inBook: false)
                c.sourceID = s.id
                c.creatorID = friend.id
                return c
            }
            copies.forEach { context.insert($0) }
            context.insert(Pack(title: "Sponsors Pack", fromFriend: name, stickers: copies, coverImageData: cover))
        }
        try? context.save()
    }

    private static func png(_ name: String) -> Data? {
        guard let url = Bundle.main.url(forResource: name, withExtension: "png") else { return nil }
        return try? Data(contentsOf: url)
    }
}

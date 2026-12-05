import Foundation
import SwiftData
import UIKit

/// Seeds the Draki Pink Hackathon sponsors as collectible collections: one `Friend` per sponsor
/// (avatar = their real-logo sticker) with a catalog of logo + lore/meme stickers (bundled PNGs in
/// Resources/Seed/Sponsors), plus one sealed pack per sponsor.
///
/// Ordering: sponsor packs get the newest `createdAt` (OpenAI first) so they top the Packs carousel,
/// and sponsor friends get the oldest `createdAt` so they lead the get-pack chooser and the Book.
/// The three sponsors the app actually runs on (OpenAI, Runware, Context.dev) come first.
///
/// Migration: bumping `version` removes the old sponsor rows (incl. the legacy single
/// "Draki Pink Sponsors" collection) and reseeds, leaving the friends' data alone.
/// Idempotent: also reseeds whenever any sponsor collection is missing (e.g. after "Reset demo data").
enum SponsorSeed {
    static let version = 5
    private static let versionKey = "sponsorSeedVersion"
    private static let legacyName = "Draki Pink Sponsors"

    private struct Item {
        let file: String
        let name: String
        let flavor: String
        let stats: [(String, Int)]
        let rarity: Rarity
    }

    private struct Sponsor {
        let name: String
        let logo: String
        let items: [Item]
        /// Files dealt into the sealed welcome pack (5: the logo sticker + 4 others).
        let pack: [String]
    }

    /// Names of every sponsor collection (plus the legacy combined one), so features like
    /// friend trading can leave sponsors out.
    static var sponsorNames: Set<String> { Set(sponsors.map(\.name)).union([legacyName]) }
    /// Sponsor collection names in display order (the sponsors we use first).
    static var sponsorOrder: [String] { sponsors.map(\.name) }

    private static let sponsors: [Sponsor] = [
        Sponsor(name: "OpenAI", logo: "sponsor_openai", items: [
            Item(file: "sponsor_openai", name: "OpenAI Blossom",
                 flavor: "Every sticker's name, flavor line and stats in this app was dreamed up by GPT. Thanks for the tokens!",
                 stats: [("Brainpower", 10), ("Tokens", 9), ("Vibes", 9)], rarity: .legendary),
            Item(file: "lore_openai_strawberry", name: "Strawberry Sleuth",
                 flavor: "How many r's in \"strawberry\"? Three. It counted twice, then thought about it some more.",
                 stats: [("Reasoning", 10), ("Letter Count", 3), ("Smugness", 9)], rarity: .holo),
            Item(file: "lore_openai_agi", name: "Feel the AGI",
                 flavor: "A warm, glowing feeling in the chest. Staff report it most often right before a launch.",
                 stats: [("Awe", 10), ("Glow", 9), ("Chill", 4)], rarity: .rare),
            Item(file: "lore_openai_delve", name: "Delve Diver",
                 flavor: "Let's delve into the rich tapestry of this sticker. Its favorite word, and it's not even close.",
                 stats: [("Depth", 9), ("Tapestry", 10), ("Brevity", 3)], rarity: .common),
            Item(file: "lore_openai_sora", name: "Sora Dream Reel",
                 flavor: "Named after the Japanese word for sky. Type a daydream, get a movie of it.",
                 stats: [("Imagination", 10), ("Frames", 8), ("Cloudiness", 9)], rarity: .rare),
            Item(file: "lore_openai_shipmas", name: "Shipmas Stack",
                 flavor: "Twelve days, twelve launches, one very tired dev team. We're so back.",
                 stats: [("Shipping", 10), ("Festivity", 9), ("Sleep", 2)], rarity: .common),
            Item(file: "lore_openai_hello", name: "Hello, Hundred Million",
                 flavor: "Launched as a \"research preview\" in late 2022. A hundred million people said hi within two months.",
                 stats: [("Reach", 10), ("Chattiness", 10), ("Calm", 3)], rarity: .common),
            Item(file: "lore_openai_avocado", name: "Avocado Armchair",
                 flavor: "The original DALL·E's party trick: an armchair in the shape of an avocado. Iconic furniture.",
                 stats: [("Comfort", 8), ("Creativity", 10), ("Ripeness", 9)], rarity: .rare),
            Item(file: "lore_openai_gpu", name: "Melting GPU",
                 flavor: "When everyone made cartoon portraits at once, the GPUs started melting. Please, they need a nap.",
                 stats: [("Heat", 10), ("Demand", 10), ("Rest", 1)], rarity: .common),
        ], pack: ["sponsor_openai", "lore_openai_strawberry", "lore_openai_delve", "lore_openai_avocado", "lore_openai_gpu"]),

        Sponsor(name: "Runware", logo: "sponsor_runware", items: [
            Item(file: "sponsor_runware", name: "Runware Pixel Rocket",
                 flavor: "Our fallback stylist: when GPT Image is busy, Runware paints the sticker pink in a blink.",
                 stats: [("Speed", 10), ("Pixels", 9), ("Range", 9)], rarity: .legendary),
            Item(file: "lore_runware_sonic", name: "Sonic Sprinter",
                 flavor: "The Sonic Inference Engine: custom servers built from the ground up just to go fast.",
                 stats: [("Speed", 10), ("Stamina", 8), ("Hardware", 10)], rarity: .holo),
            Item(file: "lore_runware_stopwatch", name: "Sub-Second Stopwatch",
                 flavor: "Images in under two seconds. The demo request on their homepage clocks in at 1.4s.",
                 stats: [("Latency", 10), ("Precision", 9), ("Patience", 2)], rarity: .rare),
            Item(file: "lore_runware_rocket", name: "Pixel Liftoff",
                 flavor: "One API call, liftoff. Sub-second media generation, optimized all the way down to the OS.",
                 stats: [("Thrust", 9), ("Pixels", 10), ("Altitude", 8)], rarity: .rare),
            Item(file: "lore_runware_zoo", name: "Model Zoo",
                 flavor: "Hundreds of thousands of models behind one API. Every palette has a friend.",
                 stats: [("Variety", 10), ("Friends", 10), ("Order", 4)], rarity: .common),
            Item(file: "lore_runware_piggy", name: "Thrifty Piggy",
                 flavor: "Up to 90% below market rates. This piggy paints more and spends less.",
                 stats: [("Savings", 10), ("Art", 7), ("Oink", 8)], rarity: .common),
            Item(file: "lore_runware_brush", name: "Glow-Up Brush",
                 flavor: "In this very app it repaints your photo into a glossy pink sticker, image to image.",
                 stats: [("Style", 10), ("Speed", 9), ("Pinkness", 10)], rarity: .rare),
            Item(file: "lore_runware_video", name: "Frame Factory",
                 flavor: "Not just stills: video models ride the same fast lane.",
                 stats: [("Frames", 9), ("Motion", 10), ("Popcorn", 7)], rarity: .common),
            Item(file: "lore_runware_lora", name: "LoRA Snap-In",
                 flavor: "Click in a LoRA or a ControlNet and the model learns a new trick on the spot.",
                 stats: [("Tricks", 10), ("Fit", 9), ("Flex", 8)], rarity: .common),
        ], pack: ["sponsor_runware", "lore_runware_sonic", "lore_runware_piggy", "lore_runware_brush", "lore_runware_video"]),

        Sponsor(name: "Context.dev", logo: "sponsor_contextdev", items: [
            Item(file: "sponsor_contextdev", name: "Context.dev Know-It-All",
                 flavor: "Searches the live web so every place sticker knows its story. It even fetched these logos!",
                 stats: [("Recall", 9), ("Freshness", 9), ("Curiosity", 10)], rarity: .legendary),
            Item(file: "lore_contextdev_butterfly", name: "Brand.dev Butterfly",
                 flavor: "Once Brand.dev, now Context.dev: it grew from logos and colors into the whole web.",
                 stats: [("Glow-up", 10), ("Colors", 9), ("Wingspan", 8)], rarity: .holo),
            Item(file: "lore_contextdev_magnifier", name: "Markdown Magnifier",
                 flavor: "Point it at any webpage and it reads it back as tidy markdown an agent can actually use.",
                 stats: [("Tidiness", 10), ("Scrape", 9), ("Squint", 7)], rarity: .rare),
            Item(file: "lore_contextdev_fetch", name: "Logo Fetcher",
                 flavor: "Throw it a domain, it brings back the logo, colors and fonts. Good API. Very good API.",
                 stats: [("Fetch", 10), ("Loyalty", 10), ("Fonts", 8)], rarity: .common),
            Item(file: "lore_contextdev_spider", name: "Sitemap Spider",
                 flavor: "Hand it a sitemap and it crawls the whole site, page by page. Friendliest spider on the web.",
                 stats: [("Crawl", 10), ("Legs", 8), ("Manners", 10)], rarity: .rare),
            Item(file: "lore_contextdev_palette", name: "Brand Palette",
                 flavor: "Logos, colors, fonts and socials, all pulled from nothing but a domain name.",
                 stats: [("Colors", 10), ("Fonts", 8), ("Taste", 9)], rarity: .common),
            Item(file: "lore_contextdev_receipt", name: "Receipt Decoder",
                 flavor: "Turns cryptic card statement squiggles into the actual store you bought from.",
                 stats: [("Decoding", 10), ("Clarity", 9), ("Mystery", 2)], rarity: .rare),
            Item(file: "lore_contextdev_purse", name: "Credit Purse",
                 flavor: "Scrape a page, spend one credit. A very honest little purse.",
                 stats: [("Thrift", 9), ("Honesty", 10), ("Jingle", 8)], rarity: .common),
            Item(file: "lore_contextdev_robot", name: "Agent Snack Time",
                 flavor: "Real-time web data, served structured, straight to hungry AI agents.",
                 stats: [("Freshness", 10), ("Appetite", 9), ("Structure", 10)], rarity: .common),
        ], pack: ["sponsor_contextdev", "lore_contextdev_butterfly", "lore_contextdev_fetch", "lore_contextdev_spider", "lore_contextdev_palette"]),

        Sponsor(name: "LingCode", logo: "sponsor_lingcode", items: [
            Item(file: "sponsor_lingcode", name: "LingCode Curly Crew",
                 flavor: "Turn your idea into a real app, with curly braces doing all the heavy lifting.",
                 stats: [("Shipping", 9), ("Curliness", 10), ("Builder Vibes", 8)], rarity: .rare),
            Item(file: "lore_lingcode_braces", name: "Brace Buddy",
                 flavor: "A fluffy pair of curly braces hugging a bright idea. Opens every app, closes every scope.",
                 stats: [("Hugs", 10), ("Scope", 9), ("Syntax", 8)], rarity: .holo),
            Item(file: "lore_lingcode_agents", name: "Agent Squad",
                 flavor: "A native macOS IDE with a whole team of AI agents you control. Pick your own model.",
                 stats: [("Teamwork", 10), ("Control", 9), ("Native", 10)], rarity: .rare),
            Item(file: "lore_lingcode_napkin", name: "Napkin to App",
                 flavor: "From a doodle on a napkin to Apple, Android and web: build, run, debug, ship.",
                 stats: [("Idea", 9), ("Platforms", 10), ("Doodles", 8)], rarity: .common),
            Item(file: "lore_lingcode_screens", name: "Every Screen Squad",
                 flavor: "One native Mac IDE for Apple, Android and web. Every screen gets an invite.",
                 stats: [("Platforms", 10), ("Teamwork", 10), ("Native", 10)], rarity: .legendary),
            Item(file: "lore_lingcode_trio", name: "CLI Trio",
                 flavor: "Claude Code, Codex and Gemini CLI, all built in and taking turns at the keyboard.",
                 stats: [("Choice", 10), ("Harmony", 8), ("Typing", 9)], rarity: .rare),
            Item(file: "lore_lingcode_ladybug", name: "Debug Ladybug",
                 flavor: "Build, run, debug: the only bug that's welcome here.",
                 stats: [("Fixes", 9), ("Spots", 10), ("Cuteness", 10)], rarity: .common),
            Item(file: "lore_lingcode_guard", name: "Edit Guardian",
                 flavor: "Guarded edits, so an overeager agent can't wreck your project.",
                 stats: [("Defense", 10), ("Calm", 9), ("Undo", 8)], rarity: .common),
            Item(file: "lore_lingcode_sim", name: "Sim Buddy",
                 flavor: "Hit run, a simulator pops up, and your app takes its first steps.",
                 stats: [("Launch", 9), ("Wobble", 4), ("Joy", 10)], rarity: .common),
        ], pack: ["sponsor_lingcode", "lore_lingcode_braces", "lore_lingcode_napkin", "lore_lingcode_screens", "lore_lingcode_ladybug"]),

        Sponsor(name: "Boat", logo: "sponsor_boat", items: [
            Item(file: "sponsor_boat", name: "Boat Sandbox Sailor",
                 flavor: "Spins up a cozy Ubuntu sandbox for your agents in a blink. All aboard!",
                 stats: [("Uptime", 8), ("Forkiness", 9), ("Seaworthy", 9)], rarity: .rare),
            Item(file: "lore_boat_sandbox", name: "Sandbox Sloop",
                 flavor: "A boat in a sandbox, a sandbox for your agents. `boat new` and you're sailing.",
                 stats: [("Isolation", 10), ("Sand", 9), ("Fun", 10)], rarity: .holo),
            Item(file: "lore_boat_cabin", name: "Houseboat VM",
                 flavor: "A full persistent Ubuntu machine: Docker, systemd, cron. Your agent's cozy home on the water.",
                 stats: [("Coziness", 10), ("Persistence", 9), ("Docker", 9)], rarity: .rare),
            Item(file: "lore_boat_anchor", name: "Sleepy Anchor",
                 flavor: "Per-second billing, and a stopped sandbox costs nothing. Drop anchor and nap freely.",
                 stats: [("Naps", 10), ("Thrift", 9), ("Weight", 7)], rarity: .common),
            Item(file: "lore_boat_fork", name: "Fork Fleet",
                 flavor: "`boat fork` clones a whole sandbox from a disk snapshot. Instant twin boats.",
                 stats: [("Clones", 10), ("Speed", 10), ("Twinning", 10)], rarity: .legendary),
            Item(file: "lore_boat_porthole", name: "60fps Porthole",
                 flavor: "Every sandbox streams a virtual desktop at 60 fps. Watch your agent work.",
                 stats: [("Frames", 10), ("View", 9), ("Smoothness", 10)], rarity: .rare),
            Item(file: "lore_boat_lighthouse", name: "Host Lighthouse",
                 flavor: "`boat host` beams any port out to a public HTTPS URL.",
                 stats: [("Reach", 9), ("Glow", 10), ("Security", 8)], rarity: .common),
            Item(file: "lore_boat_bottle", name: "Message in a Bottle",
                 flavor: "`boat events` fishes out your agent's messages and tool calls.",
                 stats: [("Messages", 10), ("Drift", 6), ("Cork", 8)], rarity: .common),
            Item(file: "lore_boat_captain", name: "Captain Agent",
                 flavor: "Claude Code, Codex, OpenCode: whoever's at the wheel, Boat gives them a ship.",
                 stats: [("Steering", 9), ("Bravery", 10), ("Hats", 10)], rarity: .common),
        ], pack: ["sponsor_boat", "lore_boat_sandbox", "lore_boat_anchor", "lore_boat_fork", "lore_boat_lighthouse"]),

        Sponsor(name: "TrustedRouter", logo: "sponsor_trustedrouter", items: [
            Item(file: "sponsor_trustedrouter", name: "TrustedRouter Pathfinder",
                 flavor: "One OpenAI-compatible base URL, hundreds of models, and a route you can actually verify.",
                 stats: [("Routes", 9), ("Trust", 10), ("Swap Speed", 8)], rarity: .rare),
            Item(file: "lore_trusted_shield", name: "Heart Shield Router",
                 flavor: "End-to-end encrypted, running in confidential computing, so not even the router can peek.",
                 stats: [("Privacy", 10), ("Loyalty", 10), ("Failover", 8)], rarity: .holo),
            Item(file: "lore_trusted_envelope", name: "Sealed Prompt",
                 flavor: "No prompt logs, no output logs. What you send stays sealed with a little pink lock.",
                 stats: [("Secrecy", 10), ("Coziness", 8), ("Logs", 0)], rarity: .rare),
            Item(file: "lore_trusted_torch", name: "Prometheus Torch",
                 flavor: "NYTE's fusion presets blend several models into one flame. Prometheus brought the fire.",
                 stats: [("Fusion", 9), ("Warmth", 8), ("Brightness", 10)], rarity: .common),
            Item(file: "lore_trusted_council", name: "Council of Six",
                 flavor: "Prometheus 4.0 asks six open-weight models, then fuses their answers into one.",
                 stats: [("Wisdom", 10), ("Fusion", 10), ("Debate", 9)], rarity: .legendary),
            Item(file: "lore_trusted_compass", name: "Six-Hundred Paths",
                 flavor: "One API, 600+ models from 80-plus providers. The compass always finds a route.",
                 stats: [("Routes", 10), ("Choice", 10), ("Lost", 0)], rarity: .rare),
            Item(file: "lore_trusted_chest", name: "Open Router Box",
                 flavor: "The routing code is open source. Peek inside: nothing up its sleeve.",
                 stats: [("Openness", 10), ("Gears", 9), ("Secrets", 0)], rarity: .common),
            Item(file: "lore_trusted_tokens", name: "Token Waterfall",
                 flavor: "Billions of tokens a day by their count, flowing and still sealed.",
                 stats: [("Flow", 10), ("Seal", 10), ("Splash", 7)], rarity: .common),
            Item(file: "lore_trusted_keys", name: "Twin Keys",
                 flavor: "NYTE and TrustedRouter share keys and balances. Same preset, two prefixes.",
                 stats: [("Sharing", 10), ("Twinning", 9), ("Jingle", 8)], rarity: .common),
        ], pack: ["sponsor_trustedrouter", "lore_trusted_shield", "lore_trusted_torch", "lore_trusted_council", "lore_trusted_compass"]),
    ]

    static func seedIfNeeded(_ context: ModelContext) {
        let names = sponsors.map(\.name)
        let present = (try? context.fetch(FetchDescriptor<Friend>()))?.filter { names.contains($0.name) }.count ?? 0
        let stored = UserDefaults.standard.integer(forKey: versionKey)
        guard stored < version || present < sponsors.count else { return }
        removeExisting(context)
        seed(context)
        try? context.save()
        UserDefaults.standard.set(version, forKey: versionKey)
    }

    /// Deletes every sponsor collection (current and legacy), its catalog, copies and packs.
    private static func removeExisting(_ context: ModelContext) {
        let names = Set(sponsors.map(\.name) + [legacyName])
        let friends = ((try? context.fetch(FetchDescriptor<Friend>())) ?? []).filter { !$0.isMe && names.contains($0.name) }
        let ids = Set(friends.map(\.id))
        for pack in (try? context.fetch(FetchDescriptor<Pack>())) ?? [] where !pack.isMine && names.contains(pack.fromFriend) {
            context.delete(pack)
        }
        try? context.save()
        for s in (try? context.fetch(FetchDescriptor<Sticker>())) ?? [] {
            let bySponsor = s.creatorID.map(ids.contains) ?? false
            if bySponsor || names.contains(s.createdBy) { context.delete(s) }
        }
        friends.forEach { context.delete($0) }
        try? context.save()
    }

    private static func seed(_ context: ModelContext) {
        let now = Date.now
        for (index, sponsor) in sponsors.enumerated() {
            let name = sponsor.name
            let logo = png(sponsor.logo)
            let friend = Friend(name: name, avatarData: logo)
            friend.avatarIsSticker = logo != nil
            // Oldest friends first in the chooser and Book: sponsors lead, in order.
            friend.createdAt = Date(timeIntervalSince1970: 1_000_000 + Double(index))
            context.insert(friend)

            var catalog: [String: Sticker] = [:]
            for (i, item) in sponsor.items.enumerated() {
                let s = Sticker(kind: .thing, imageData: png(item.file), name: item.name, flavor: item.flavor,
                                story: item.flavor, stats: item.stats.map { StickerStat(name: $0.0, value: $0.1) },
                                rarity: item.rarity, createdBy: name,
                                createdAt: friend.createdAt.addingTimeInterval(Double(i)), inBook: false)
                s.isCatalog = true
                s.creatorID = friend.id
                context.insert(s)
                catalog[item.file] = s
            }

            // Packs open to exactly Pack.size stickers; keep the rarest (the Legendary) in, then fill in list order.
            let listed = sponsor.pack.compactMap { catalog[$0] }
            let rarest = listed.max { $0.rarity < $1.rarity }
            let picked = ([rarest].compactMap { $0 } + listed.filter { $0.id != rarest?.id }).prefix(Pack.size)
            let copies = picked.map { s in
                let c = Sticker(kind: s.kind, imageData: s.imageData, name: s.name, flavor: s.flavor, story: s.story,
                                stats: s.stats, rarity: s.rarity, createdBy: name, inBook: false)
                c.sourceID = s.id
                c.creatorID = friend.id
                return c
            }
            copies.forEach { context.insert($0) }
            let pack = Pack(title: "\(name) Pack", fromFriend: name, stickers: copies, coverImageData: logo)
            // Newest packs first in the carousel: OpenAI on top, then the rest in order.
            pack.createdAt = now.addingTimeInterval(-Double(index))
            context.insert(pack)
        }
    }

    private static func png(_ name: String) -> Data? {
        guard let url = Bundle.main.url(forResource: name, withExtension: "png") else { return nil }
        return try? Data(contentsOf: url)
    }
}

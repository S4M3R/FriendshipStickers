import Foundation

/// Offline card text: plausible names, flavor, stats and weighted rarity from the story alone (any subject).
enum FallbackTextGenerator {
    private static let stopwords: Set<String> = [
        "the", "and", "always", "never", "with", "that", "this", "they", "their", "she", "her", "his", "him",
        "for", "from", "every", "about", "just", "really", "very", "into", "when", "what", "who", "has",
        "have", "was", "were", "are", "our", "your", "you", "but", "not", "all", "one", "some", "most",
        "like", "best", "friend", "place", "time", "will", "would", "could", "orders", "does", "did",
    ]
    private static let friendTitles = ["Captain", "Spicy", "Lil", "Chaotic", "Sir", "Sparkly", "Turbo", "Cosmic"]
    private static let placeTitles = ["Secret", "Cozy", "The Pink", "Hidden", "Lil", "Dreamy"]
    /// Nicknames for when there's no story to mine a name from.
    private static let friendNouns = [
        "Bestie", "Sparkle", "Glitterbug", "Sunbeam", "Gremlin", "Cupcake", "Legend",
        "Bean", "Disco", "Pickle", "Comet", "Marshmallow", "Noodle", "Bubblegum",
    ]
    private static let friendFlavors = [
        "Certified bestie. Handle with glitter.",
        "Shows up late, leaves legendary.",
        "Main character energy, side quest expert.",
        "Ten out of ten would group chat again.",
        "Caught in 4K being iconic.",
        "Powered by snacks and pure vibes.",
        "Rare spawn. Do not let them despawn.",
        "Reply speed: instant. Gossip: premium.",
    ]
    private static let placeFlavors = [
        "A spot worth the detour.",
        "Where good afternoons go to stretch out.",
        "Ask for the corner seat. Trust us.",
        "Locals pretend it's not their favorite.",
    ]
    private static let hiddenHints = ["hidden", "secret", "unmarked", "speakeasy", "locals", "tucked", "no sign", "underground", "obscure", "tiny"]

    static func make(kind: StickerKind, story: String, placeName: String,
                     placeContext: PlaceContext?) -> StickerText {
        switch kind {
        case .friend: friend(story: story)
        case .place: place(name: placeName, story: story, context: placeContext)
        case .thing: thing(story: story)
        }
    }

    // MARK: Thing

    private static let thingTitles = ["Shiny", "Lil", "Cosmic", "Pocket", "Mystery", "Sparkly", "Turbo", "Royal"]
    private static let thingNouns = [
        "Treasure", "Trinket", "Gizmo", "Relic", "Doodad", "Curio", "Artifact", "Wonder", "Gadget", "Find",
    ]
    private static let thingFlavors = [
        "Found in the wild. Now officially iconic.",
        "Small thing, big main character energy.",
        "Certified pink. Handle with glitter.",
        "Rare spawn. Collect before it wanders off.",
        "Ten out of ten, would sticker again.",
        "Looks ordinary. Is secretly legendary.",
    ]
    private static let thingStats = ["Vibes", "Sparkle", "Charm", "Mystery", "Cuteness", "Chaos", "Shine", "Pocketability"]

    /// Generic card for anything: works for a mug, a dog, a plant or a sandwich.
    private static func thing(story: String) -> StickerText {
        let keyword = tokens(story).max { $0.count < $1.count }
        let noun = keyword.map { String($0.capitalized.prefix(14)) } ?? thingNouns.randomElement()!
        let name = "\(thingTitles.randomElement()!) \(noun)"
        let flavor = story.isEmpty ? thingFlavors.randomElement()! : clip(story)
        let stats = thingStats.shuffled().prefix(3).map { StickerStat(name: $0, value: Int.random(in: 4...10)) }
        return StickerText(name: name, flavor: flavor, stats: Array(stats), rarity: friendRarity(story: story),
                           kind: .thing)
    }

    // MARK: Friend

    private static func friend(story: String) -> StickerText {
        let words = tokens(story)
        // A capitalized word that isn't the first word is probably a name.
        let rawWords = story.split(whereSeparator: { !$0.isLetter }).map(String.init)
        let properName = rawWords.dropFirst().first { $0.first?.isUppercase == true && $0.count > 2 }
            ?? rawWords.first { $0.first?.isUppercase == true && $0.count > 2 && !stopwords.contains($0.lowercased()) }
        let keyword = words.max { $0.count < $1.count }
        let subject = properName ?? keyword?.capitalized ?? friendNouns.randomElement()!
        var title = friendTitles.randomElement()!
        if title == subject { title = "Lil" }
        let name = "\(title) \(subject)"

        let flavor = story.isEmpty ? friendFlavors.randomElement()! : clip(story)
        let excite = story.filter { $0 == "!" }.count
        let wild = ["crazy", "wild", "chaos", "party", "weird", "loud", "dance"].filter { story.lowercased().contains($0) }.count
        let chaos = min(10, Int.random(in: 3...7) + excite + wild * 2)
        let fun = (keyword.map { $0.capitalized } ?? ["Vibes", "Snacks", "Sass"].randomElement()!)
        let stats = [
            StickerStat(name: "Chaos", value: chaos),
            StickerStat(name: "Loyalty", value: Int.random(in: 6...10)),
            StickerStat(name: fun == "Chaos" || fun == "Loyalty" ? "Vibes" : String(fun.prefix(12)), value: Int.random(in: 5...10)),
        ]
        return StickerText(name: name, flavor: flavor, stats: stats, rarity: friendRarity(story: story))
    }

    /// Random, weighted by the story: longer, louder stories skew rarer.
    /// No story -> a flat mostly-common roll (50/30/14/6) so every snap still has a shot at a shiny.
    static func friendRarity(story: String) -> Rarity {
        if story.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return weightedPick([(.common, 50), (.rare, 30), (.holo, 14), (.legendary, 6)])
        }
        let bonus = min(Double(story.count) / 40, 2)
            + Double(min(story.filter { $0 == "!" }.count, 3)) * 0.7
            + (story.unicodeScalars.contains { $0.properties.isEmoji && $0.value > 0x2000 } ? 0.7 : 0)
        let weights: [(Rarity, Double)] = [
            (.common, max(20, 55 - bonus * 9)),
            (.rare, 28),
            (.holo, 12 + bonus * 5),
            (.legendary, 5 + bonus * 4),
        ]
        return weightedPick(weights)
    }

    // MARK: Place

    private static func place(name: String, story: String, context: PlaceContext?) -> StickerText {
        let clean = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let title: String
        if clean.isEmpty {
            title = "\(placeTitles.randomElement()!) Spot"
        } else if clean.split(separator: " ").count == 1 {
            title = "\(placeTitles.randomElement()!) \(clean.capitalized)"
        } else {
            title = clean
        }
        let hidden = hiddenness(story: story, context: context)
        let flavor = story.isEmpty ? placeFlavors.randomElement()! : clip(story)
        let fun = ["Vibes", "Snacks", "Views", "Magic", "Charm"].randomElement()!
        let stats = [
            StickerStat(name: "Coziness", value: Int.random(in: 5...10)),
            StickerStat(name: "Hidden-ness", value: hidden),
            StickerStat(name: fun, value: Int.random(in: 6...10)),
        ]
        return StickerText(name: String(title.prefix(28)), flavor: flavor, stats: stats, rarity: placeRarity(hiddenness: hidden))
    }

    /// 0-10 guess at how hidden a place is from the note and web results.
    static func hiddenness(story: String, context: PlaceContext?) -> Int {
        let text = (story + " " + (context?.summary ?? "")).lowercased()
        var score = Double.random(in: 3...6)
        score += Double(hiddenHints.filter { text.contains($0) }.count) * 1.5
        if let context {
            if context.resultCount == 0 { score += 3 } else if context.resultCount <= 2 { score += 1.5 }
            if text.contains("famous") || text.contains("popular") || text.contains("chain") { score -= 2 }
        }
        return min(10, max(1, Int(score.rounded())))
    }

    static func placeRarity(hiddenness: Int) -> Rarity {
        switch hiddenness {
        case 9...: .legendary
        case 7...8: .holo
        case 5...6: .rare
        default: .common
        }
    }

    // MARK: Helpers

    private static func tokens(_ s: String) -> [String] {
        s.lowercased().split(whereSeparator: { !$0.isLetter }).map(String.init)
            .filter { $0.count > 3 && !stopwords.contains($0) }
    }

    private static func clip(_ s: String) -> String {
        let t = s.trimmingCharacters(in: .whitespacesAndNewlines)
        return t.count <= 90 ? t : String(t.prefix(87)) + "..."
    }

    private static func weightedPick(_ weights: [(Rarity, Double)]) -> Rarity {
        let total = weights.reduce(0) { $0 + $1.1 }
        var roll = Double.random(in: 0..<total)
        for (r, w) in weights {
            if roll < w { return r }
            roll -= w
        }
        return .common
    }
}

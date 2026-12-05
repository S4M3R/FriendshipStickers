import Foundation

/// Card copy for a sticker. Decoded from OpenAI JSON or produced by `FallbackTextGenerator`.
struct StickerText: Codable, Sendable {
    var name: String
    var flavor: String
    var stats: [StickerStat]
    var rarity: Rarity
    /// What the text model thinks the photo shows (person/place/thing). Nil when not classified.
    var kind: StickerKind?

    enum CodingKeys: String, CodingKey { case name, flavor, stats, rarity, kind }

    init(name: String, flavor: String, stats: [StickerStat], rarity: Rarity, kind: StickerKind? = nil) {
        self.name = name
        self.flavor = flavor
        self.stats = stats
        self.rarity = rarity
        self.kind = kind
    }

    /// Lenient decoding: stat values may arrive as numbers or strings, rarity in any case.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        name = try c.decode(String.self, forKey: .name)
        flavor = (try? c.decode(String.self, forKey: .flavor)) ?? ""
        let raw = (try? c.decode([LooseStat].self, forKey: .stats)) ?? []
        stats = raw.map { StickerStat(name: $0.name, value: min(10, max(0, $0.value))) }
        let r = ((try? c.decode(String.self, forKey: .rarity)) ?? "common").lowercased()
        rarity = Rarity(rawValue: r) ?? .common
        kind = (try? c.decode(String.self, forKey: .kind)).flatMap { StickerKind(classification: $0) }
    }

    private struct LooseStat: Decodable {
        let name: String
        let value: Int
        enum CodingKeys: String, CodingKey { case name, value }
        init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            name = try c.decode(String.self, forKey: .name)
            if let i = try? c.decode(Int.self, forKey: .value) {
                value = i
            } else if let d = try? c.decode(Double.self, forKey: .value) {
                value = Int(d.rounded())
            } else if let s = try? c.decode(String.self, forKey: .value), let i = Int(s) {
                value = i
            } else {
                value = 5
            }
        }
    }
}

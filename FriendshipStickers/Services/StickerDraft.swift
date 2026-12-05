import Foundation

/// Everything needed to build a `Sticker` model. Produced by `StickerPipeline`.
struct StickerDraft: Sendable {
    var kind: StickerKind
    /// Final transparent PNG.
    var imageData: Data?
    var name: String
    var flavor: String
    /// Friend: the one-line story. Place: the place name (plus story if given).
    var story: String
    var stats: [StickerStat]
    var rarity: Rarity

    func makeSticker(createdBy: String = "You") -> Sticker {
        Sticker(kind: kind, imageData: imageData, name: name, flavor: flavor, story: story,
                stats: stats, rarity: rarity, createdBy: createdBy, inBook: true)
    }
}

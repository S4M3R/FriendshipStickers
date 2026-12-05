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
    /// Where it was made (nil: no location). `placeName`: nearby venue, when one was found.
    var latitude: Double? = nil
    var longitude: Double? = nil
    var placeName: String? = nil
    /// Venue + Context.dev lore for place stickers.
    var placeInfo: PlaceInfo? = nil

    func makeSticker(createdBy: String = "You") -> Sticker {
        let sticker = Sticker(kind: kind, imageData: imageData, name: name, flavor: flavor, story: story,
                stats: stats, rarity: rarity, createdBy: createdBy, inBook: true)
        sticker.latitude = latitude
        sticker.longitude = longitude
        sticker.placeName = placeName
        sticker.placeInfoData = placeInfo?.encoded
        return sticker
    }
}

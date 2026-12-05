import Foundation
import SwiftData
import UIKit

@Model
final class Sticker {
    @Attribute(.unique) var id: UUID
    var kindRaw: String
    /// Final sticker PNG (cutout + border + styling), transparent background.
    @Attribute(.externalStorage) var imageData: Data?
    var name: String
    var flavor: String
    /// The user's one-line story (friend) or place name (place).
    var story: String
    var statsData: Data
    var rarityRaw: String
    var createdBy: String
    var createdAt: Date
    /// False while the sticker is still sealed inside an unopened pack.
    var inBook: Bool
    var pack: Pack?
    /// Catalog original this sticker was copied from (dealt packs). Nil for originals.
    /// Collection progress counts `sourceID ?? id`, so copies of one original count once.
    var sourceID: UUID?
    /// `Friend.id` of the person who made it (nil on legacy rows: fall back to `createdBy`).
    var creatorID: UUID?
    /// True for a friend's collection original: never shown itself, only dealt as copies.
    var isCatalog: Bool = false
    /// Where it was made (additive, optional: old rows stay nil).
    var latitude: Double?
    var longitude: Double?
    /// Nearby venue name (MapKit), when one was found.
    var placeName: String?
    /// JSON-encoded `PlaceInfo` (venue + Context.dev lore + fun facts). Additive, optional.
    var placeInfoData: Data?

    init(kind: StickerKind, imageData: Data?, name: String, flavor: String, story: String,
         stats: [StickerStat], rarity: Rarity, createdBy: String = "You",
         createdAt: Date = .now, inBook: Bool = true) {
        self.id = UUID()
        self.kindRaw = kind.rawValue
        self.imageData = imageData
        self.name = name
        self.flavor = flavor
        self.story = story
        self.statsData = (try? JSONEncoder().encode(stats)) ?? Data()
        self.rarityRaw = rarity.rawValue
        self.createdBy = createdBy
        self.createdAt = createdAt
        self.inBook = inBook
    }

    var kind: StickerKind {
        get { StickerKind(rawValue: kindRaw) ?? .friend }
        set { kindRaw = newValue.rawValue }
    }
    var rarity: Rarity {
        get { Rarity(rawValue: rarityRaw) ?? .common }
        set { rarityRaw = newValue.rawValue }
    }
    var stats: [StickerStat] {
        get { (try? JSONDecoder().decode([StickerStat].self, from: statsData)) ?? [] }
        set { statsData = (try? JSONEncoder().encode(newValue)) ?? Data() }
    }
    /// Identity for collection progress: the catalog original this is (a copy of).
    var collectibleKey: UUID { sourceID ?? id }
    /// One of the user's own creations (not a copy, not a friend's catalog item).
    var isOwnOriginal: Bool { !isCatalog && sourceID == nil && createdBy == "You" }
    /// Decoded place lore (nil for non-place stickers and older rows).
    var placeInfo: PlaceInfo? {
        get { PlaceInfo.decode(placeInfoData) }
        set { placeInfoData = newValue?.encoded }
    }
    var hasLocation: Bool { latitude != nil && longitude != nil }
    var uiImage: UIImage? { imageData.flatMap(UIImage.init(data:)) }
}

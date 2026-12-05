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
    var uiImage: UIImage? { imageData.flatMap(UIImage.init(data:)) }
}

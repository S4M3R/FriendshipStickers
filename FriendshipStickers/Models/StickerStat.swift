import Foundation

/// One stat line on a sticker, value 0...10.
struct StickerStat: Codable, Hashable, Identifiable {
    var name: String
    var value: Int
    var id: String { name }
}

import Foundation

enum StickerKind: String, Codable, CaseIterable, Identifiable {
    case friend, place
    var id: String { rawValue }
    var label: String { self == .friend ? "Friend" : "Place" }
    var symbol: String { self == .friend ? "person.fill" : "mappin.and.ellipse" }
}

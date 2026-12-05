import Foundation

/// What a sticker shows. `.thing` covers anything that's not a person or a place (pets, food, objects...).
/// Stored as a String (`Sticker.kindRaw`), so adding cases is safe for existing data.
enum StickerKind: String, Codable, CaseIterable, Identifiable {
    case friend, place, thing
    var id: String { rawValue }

    var label: String {
        switch self {
        case .friend: "Friend"
        case .place: "Place"
        case .thing: "Thing"
        }
    }

    var symbol: String {
        switch self {
        case .friend: "person.fill"
        case .place: "mappin.and.ellipse"
        case .thing: "star.fill"
        }
    }

    /// Lenient mapping from the text model's classification ("person", "place", "thing", ...).
    init?(classification raw: String) {
        switch raw.lowercased().trimmingCharacters(in: .whitespacesAndNewlines) {
        case "person", "people", "friend", "human": self = .friend
        case "place", "venue", "landscape", "scene", "location": self = .place
        case "": return nil
        default: self = .thing
        }
    }
}

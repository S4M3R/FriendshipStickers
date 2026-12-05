import Foundation

enum BookFilter: String, CaseIterable, Identifiable {
    case all, friends, places
    var id: String { rawValue }

    var label: String {
        switch self {
        case .all: "All"
        case .friends: "Friends"
        case .places: "Places"
        }
    }

    var symbol: String {
        switch self {
        case .all: "square.grid.2x2.fill"
        case .friends: StickerKind.friend.symbol
        case .places: StickerKind.place.symbol
        }
    }

    var kind: StickerKind? {
        switch self {
        case .all: nil
        case .friends: .friend
        case .places: .place
        }
    }
}

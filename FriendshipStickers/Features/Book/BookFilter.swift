import Foundation

enum BookFilter: String, CaseIterable, Identifiable {
    case all, friends, places, things
    var id: String { rawValue }

    var label: String {
        switch self {
        case .all: "All"
        case .friends: "People"
        case .places: "Places"
        case .things: "Things"
        }
    }

    var symbol: String {
        switch self {
        case .all: "square.grid.2x2.fill"
        case .friends: StickerKind.friend.symbol
        case .places: StickerKind.place.symbol
        case .things: StickerKind.thing.symbol
        }
    }

    var kind: StickerKind? {
        switch self {
        case .all: nil
        case .friends: .friend
        case .places: .place
        case .things: .thing
        }
    }
}

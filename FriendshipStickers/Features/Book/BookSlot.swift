import Foundation

/// One slot in the sticker album: a sticker you have, or a locked silhouette of one you still need.
enum BookSlot: Identifiable {
    /// `sticker` is the in-Book sticker shown; `number` is its album number (nil for extras).
    case collected(Sticker, number: Int?)
    /// `original` is the catalog original (or own creation) still missing from the Book.
    case locked(Sticker, number: Int)

    var id: UUID {
        switch self {
        case .collected(let s, _): s.id
        case .locked(let s, _): s.id
        }
    }

    var sticker: Sticker {
        switch self {
        case .collected(let s, _), .locked(let s, _): s
        }
    }

    var isCollected: Bool {
        if case .collected = self { return true }
        return false
    }
}

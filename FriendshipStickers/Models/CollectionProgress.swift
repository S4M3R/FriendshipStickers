import Foundation

/// "X / N collected": N = distinct collectible stickers (friends' catalogs + the user's own
/// creations), X = how many of those are in the Book. Copies count once via `collectibleKey`.
struct CollectionProgress {
    let collected: Int
    let total: Int

    var fraction: Double { total == 0 ? 0 : Double(collected) / Double(total) }
    var percent: Int { Int((fraction * 100).rounded()) }

    /// Whole collection.
    init(all: [Sticker]) {
        self.init(originals: all.filter { $0.isCatalog || $0.isOwnOriginal }, all: all)
    }

    /// One person's collection.
    init(of person: Friend, all: [Sticker]) {
        self.init(originals: PackDealer.collection(of: person, in: all), all: all)
    }

    private init(originals: [Sticker], all: [Sticker]) {
        let inBook = Set(all.filter(\.inBook).map(\.collectibleKey))
        total = originals.count
        collected = originals.filter { inBook.contains($0.id) }.count
    }
}

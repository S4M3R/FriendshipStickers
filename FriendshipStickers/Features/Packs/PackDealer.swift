import Foundation
import SwiftData

/// Deals a new sealed pack of copies from one person's collection: a friend's catalog,
/// or (for the user) their own created stickers. Copies are new `Sticker` rows
/// (inBook = false, `sourceID` = the original), so the demo never runs dry.
enum PackDealer {
    /// The stickers a person's packs are dealt from.
    static func collection(of person: Friend, in all: [Sticker]) -> [Sticker] {
        person.isMe ? all.filter(\.isOwnOriginal) : all.filter { $0.isCatalog && $0.creatorID == person.id }
    }

    /// Nil when the person has nothing to deal (e.g. the user hasn't made a sticker yet).
    @discardableResult
    static func deal(from person: Friend, in context: ModelContext, size: Int = Pack.size, saving: Bool = true) -> Pack? {
        let all = (try? context.fetch(FetchDescriptor<Sticker>())) ?? []
        let source = collection(of: person, in: all)
        guard !source.isEmpty else { return nil }

        // Favor stickers the user hasn't collected yet, keep one rare+ when possible.
        let owned = Set(all.filter(\.inBook).map(\.collectibleKey))
        let shuffled = source.shuffled().sorted { !owned.contains($0.id) && owned.contains($1.id) }
        var picks: [Sticker] = []
        if let rare = shuffled.first(where: { $0.rarity >= .rare }) { picks.append(rare) }
        for s in shuffled where picks.count < size && !picks.contains(where: { $0.id == s.id }) {
            picks.append(s)
        }
        while picks.count < size, let any = source.randomElement() { picks.append(any) } // tiny collections repeat

        let by = person.isMe ? "You" : person.name
        let copies = picks.map { s in
            let c = Sticker(kind: s.kind, imageData: s.imageData, name: s.name, flavor: s.flavor, story: s.story,
                            stats: s.stats, rarity: s.rarity, createdBy: by, inBook: false)
            c.sourceID = s.id
            c.creatorID = person.id
            return c
        }
        copies.forEach { context.insert($0) }
        let pack = Pack(title: person.isMe ? "My Pack" : "\(person.name)'s Pack", fromFriend: by,
                        stickers: copies, coverImageData: person.avatarImage.pngData())
        context.insert(pack)
        if saving { try? context.save() }
        return pack
    }
}

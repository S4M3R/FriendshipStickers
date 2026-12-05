import UIKit

/// Builds the album: one section per friend's collection (catalog originals), then the user's own
/// creations ("Mine"), then anything collected that belongs to neither ("Other").
/// Counting matches `CollectionProgress`: a slot is collected when an in-Book sticker's
/// `collectibleKey` is that original's id (copies count once).
enum BookAlbum {
    static func sections(friends: [Friend], all: [Sticker], inBook: [Sticker],
                         meName: String, meAvatar: UIImage?,
                         kind: StickerKind?, showsMissing: Bool) -> [BookAlbumSection] {
        // Newest in-Book sticker per original (inBook is sorted newest first).
        var have: [UUID: Sticker] = [:]
        for s in inBook where have[s.collectibleKey] == nil { have[s.collectibleKey] = s }
        var shown = Set<UUID>()

        var catalogs: [UUID: [Sticker]] = [:]
        var own: [Sticker] = []
        for s in all {
            if s.isCatalog, let owner = s.creatorID { catalogs[owner, default: []].append(s) }
            else if s.isOwnOriginal { own.append(s) }
        }

        func page(id: String, title: String, avatar: UIImage?, hint: String, originals: [Sticker]) -> BookAlbumSection? {
            let ordered = originals.sorted { ($0.createdAt, $0.name) < ($1.createdAt, $1.name) }
            var slots: [BookSlot] = []
            var got = 0
            for (i, o) in ordered.enumerated() {
                if let rep = have[o.id] {
                    got += 1
                    shown.insert(rep.id)
                    slots.append(.collected(rep, number: i + 1))
                } else {
                    slots.append(.locked(o, number: i + 1))
                }
            }
            let visible = slots.filter { slot in
                (kind == nil || slot.sticker.kind == kind) && (showsMissing || slot.isCollected)
            }
            guard !visible.isEmpty else { return nil }
            return BookAlbumSection(id: id, title: title, avatar: avatar, hint: hint,
                                    collected: got, total: ordered.count, slots: visible)
        }

        var result: [BookAlbumSection] = []
        for f in friends where !f.isMe {
            guard let originals = catalogs[f.id], !originals.isEmpty else { continue }
            if let s = page(id: f.id.uuidString, title: f.name, avatar: f.avatarImage,
                            hint: "Get packs from \(f.name) to find this one", originals: originals) {
                result.append(s)
            }
        }
        if let s = page(id: "mine", title: "Mine", avatar: meAvatar,
                        hint: "Open a pack of your own stickers to get this one back", originals: own) {
            result.append(s)
        }

        // Collected stickers with no known original (legacy rows, unknown owners).
        let extras = inBook.filter { !shown.contains($0.id) && have[$0.collectibleKey]?.id == $0.id }
            .filter { kind == nil || $0.kind == kind }
        if !extras.isEmpty {
            result.append(BookAlbumSection(id: "other", title: "Other", avatar: nil, hint: "",
                                           collected: nil, total: nil,
                                           slots: extras.map { .collected($0, number: nil) }))
        }
        return result
    }
}

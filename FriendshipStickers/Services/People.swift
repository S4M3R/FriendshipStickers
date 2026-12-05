import Observation
import SwiftData
import UIKit

/// In-memory mirror of the `Friend` rows (the user's profile + friends), so any view or model
/// (e.g. `Pack.coverImage`) can resolve a sticker's creator avatar without its own query.
/// Observable: views re-render when the profile changes. Call `reload` after edits.
@Observable
final class People {
    static let shared = People()

    struct Person {
        let id: UUID
        let name: String
        let image: UIImage
    }

    private(set) var meName = "You"
    private(set) var meAvatar: UIImage = AvatarRenderer.initial("You")
    private(set) var meID: UUID?
    private var byID: [UUID: Person] = [:]
    private var byName: [String: Person] = [:]

    func reload(from context: ModelContext) {
        let friends = (try? context.fetch(FetchDescriptor<Friend>())) ?? []
        var ids: [UUID: Person] = [:], names: [String: Person] = [:]
        for f in friends {
            let p = Person(id: f.id, name: f.name, image: f.avatarImage)
            ids[f.id] = p
            if f.isMe {
                meName = f.name
                meAvatar = p.image
                meID = f.id
            } else {
                names[f.name] = p
            }
        }
        byID = ids
        byName = names
    }

    /// Who made a sticker: display name + avatar (generated fallback for unknown legacy names).
    func creator(of sticker: Sticker) -> (name: String, image: UIImage?) {
        if let id = sticker.creatorID, let p = byID[id] {
            return id == meID ? (meName, meAvatar) : (p.name, p.image)
        }
        if sticker.createdBy == "You" { return (meName, meAvatar) }
        if let p = byName[sticker.createdBy] { return (p.name, p.image) }
        return (sticker.createdBy, FriendAvatar.image(for: sticker.createdBy))
    }
}

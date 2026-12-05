import UIKit

/// One owner's page in the album ("Maria · 3/6", "Mine", "Other"), with every slot in a stable order.
struct BookAlbumSection: Identifiable {
    let id: String
    let title: String
    let avatar: UIImage?
    /// Missing-slot hint, e.g. "Get packs from Maria to find this one".
    let hint: String
    /// Full-section progress (independent of the kind filter); nil for the extras section.
    let collected: Int?
    let total: Int?
    let slots: [BookSlot]
}

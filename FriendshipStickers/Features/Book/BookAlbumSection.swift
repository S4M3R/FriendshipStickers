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
    /// Friend's name for friend collections ("Get a pack from Maria"); nil for Mine / Other.
    var friendName: String? = nil

    var fraction: Double {
        guard let total, total > 0 else { return 0 }
        return Double(collected ?? 0) / Double(total)
    }
    var percent: Int { Int((fraction * 100).rounded()) }
    var isComplete: Bool { (total ?? 0) > 0 && collected == total }
    var have: [BookSlot] { slots.filter(\.isCollected) }
    var missing: [BookSlot] { slots.filter { !$0.isCollected } }
}

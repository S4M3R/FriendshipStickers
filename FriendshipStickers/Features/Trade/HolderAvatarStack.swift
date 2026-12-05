import SwiftUI

/// Overlapping friend avatars (first few), white-ringed.
struct HolderAvatarStack: View {
    let holders: [FriendInventory.Holder]
    var size: CGFloat = 28
    var maxShown = 3

    var body: some View {
        HStack(spacing: -size * 0.35) {
            ForEach(holders.prefix(maxShown)) { h in
                PersonAvatarView(image: h.image, size: size, isSticker: false)
                    .overlay(Circle().strokeBorder(Theme.stickerBorder, lineWidth: 2))
            }
        }
    }
}

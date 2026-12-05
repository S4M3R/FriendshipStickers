import SwiftUI

/// One friend in a holders list: avatar, name, spare status, optional trailing action.
struct HolderRow<Trailing: View>: View {
    let holder: FriendInventory.Holder
    @ViewBuilder var trailing: Trailing

    var body: some View {
        HStack(spacing: Theme.Space.m) {
            PersonAvatarView(image: holder.image, size: 44, isSticker: false)
            VStack(alignment: .leading, spacing: 2) {
                Text(holder.name)
                    .font(Theme.Fonts.headline)
                    .foregroundStyle(Theme.ink)
                Text(holder.hasSpare ? "has a spare ×\(holder.count - 1)" : "collecting")
                    .font(Theme.Fonts.caption)
                    .foregroundStyle(holder.hasSpare ? Theme.pinkInk : Theme.inkSecondary)
            }
            Spacer(minLength: 0)
            trailing
        }
        .padding(Theme.Space.m)
        .background(
            RoundedRectangle(cornerRadius: Theme.Radius.button, style: .continuous)
                .fill(Theme.pinkMist)
        )
    }
}

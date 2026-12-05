import SwiftUI

/// "Theo has 2" pill.
struct SpareCountBadge: View {
    let holder: FriendInventory.Holder

    var body: some View {
        Label("\(holder.name) has \(holder.count)", systemImage: "arrow.left.arrow.right")
            .font(Theme.Fonts.caption)
            .foregroundStyle(Theme.pinkInk)
            .lineLimit(1)
            .padding(.horizontal, Theme.Space.s)
            .padding(.vertical, Theme.Space.xs)
            .background(Capsule().fill(Theme.pink))
    }
}

import SwiftUI

/// Small pink swap badge for a missing sticker that a friend has a spare of.
struct SpareSwapBadge: View {
    let key: UUID
    @Environment(\.modelContext) private var modelContext
    private let inventory = FriendInventory.shared

    var body: some View {
        ZStack {
            Color.clear.frame(width: 1, height: 1)
            if !inventory.spareHolders(of: key).isEmpty {
                Image(systemName: "arrow.left.arrow.right")
                    .font(.system(size: 11, weight: .heavy, design: .rounded))
                    .foregroundStyle(Theme.pinkInk)
                    .frame(width: 26, height: 26)
                    .background(Circle().fill(Theme.pink))
                    .overlay(Circle().strokeBorder(Theme.stickerBorder, lineWidth: 2))
                    .shadow(color: Theme.shadow, radius: 3, y: 2)
                    .offset(x: 6, y: -6)
                    .transition(.scale.combined(with: .opacity))
            }
        }
        .onAppear { inventory.loadIfNeeded(modelContext) }
    }
}

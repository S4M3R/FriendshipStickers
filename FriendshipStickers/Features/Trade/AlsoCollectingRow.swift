import SwiftUI

/// Under a sticker you have: "Maya, Theo and 2 others collect this" + spare badges.
/// Hidden when no friend collects it. Tap opens the full list.
struct AlsoCollectingRow: View {
    let sticker: Sticker
    @Environment(\.modelContext) private var modelContext
    @State private var showsList = false
    private let inventory = FriendInventory.shared

    var body: some View {
        let holders = inventory.holders(of: sticker.collectibleKey)
        ZStack {
            Color.clear.frame(width: 1, height: 1)
            if !holders.isEmpty {
                Button { showsList = true } label: { content(holders) }
                    .buttonStyle(.plain)
            }
        }
        .onAppear { inventory.loadIfNeeded(modelContext) }
        .sheet(isPresented: $showsList) {
            AlsoCollectingSheet(stickerName: sticker.name, holders: holders)
        }
    }

    private func content(_ holders: [FriendInventory.Holder]) -> some View {
        let spares = holders.filter(\.hasSpare)
        return VStack(spacing: Theme.Space.s) {
            HStack(spacing: Theme.Space.s) {
                HolderAvatarStack(holders: holders, size: 26)
                Text("\(FriendInventory.nameList(holders.map(\.name))) collect\(holders.count == 1 ? "s" : "") this")
                    .font(Theme.Fonts.caption)
                    .foregroundStyle(Theme.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.inkSecondary)
            }
            if !spares.isEmpty {
                HStack(spacing: Theme.Space.xs) {
                    ForEach(spares.prefix(2)) { SpareCountBadge(holder: $0) }
                }
            }
        }
        .padding(.horizontal, Theme.Space.l)
        .padding(.vertical, Theme.Space.s)
        .background(Capsule().fill(Theme.pinkMist.opacity(0.85)))
        .contentShape(Capsule())
        .accessibilityElement(children: .combine)
        .accessibilityHint("Shows friends who collect this sticker")
    }
}

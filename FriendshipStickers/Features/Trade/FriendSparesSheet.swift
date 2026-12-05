import SwiftUI

/// Tapped a missing sticker a friend has a spare of: "Theo and Hana have a spare", Trade per friend.
struct FriendSparesSheet: View {
    let original: Sticker
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @State private var partner: FriendInventory.Holder?
    private let inventory = FriendInventory.shared

    var body: some View {
        Group {
            if let partner {
                TradeView(original: original, partner: partner,
                          onBack: { withAnimation(Theme.Motion.press) { self.partner = nil } },
                          onDone: { dismiss() })
                    .transition(.move(edge: .trailing).combined(with: .opacity))
            } else {
                list.transition(.move(edge: .leading).combined(with: .opacity))
            }
        }
        .background(Theme.background.ignoresSafeArea())
        .onAppear { inventory.loadIfNeeded(modelContext) }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .presentationCornerRadius(Theme.Radius.pack)
    }

    private var list: some View {
        let spares = inventory.spareHolders(of: original.id)
        return ScrollView {
            VStack(spacing: Theme.Space.l) {
                if let image = StickerImageCache.image(for: original, pointSize: 120) {
                    Image(uiImage: image).renderingMode(.template).resizable().scaledToFit()
                        .foregroundStyle(Theme.pinkDeep.opacity(0.35))
                        .frame(width: 120, height: 120)
                        .overlay(Text("?").font(Theme.Fonts.display).foregroundStyle(Theme.stickerBorder)
                                    .shadow(color: Theme.shadow, radius: 3, y: 2))
                        .padding(.top, Theme.Space.xl)
                }
                Text(spares.isEmpty ? "Nobody has a spare yet"
                     : "\(FriendInventory.nameList(spares.map(\.name))) \(spares.count == 1 ? "has" : "have") a spare")
                    .font(Theme.Fonts.title)
                    .foregroundStyle(Theme.pinkInk)
                    .multilineTextAlignment(.center)
                Text("Swap one of yours to fill this slot")
                    .font(Theme.Fonts.body)
                    .foregroundStyle(Theme.inkSecondary)
                VStack(spacing: Theme.Space.s) {
                    ForEach(spares) { h in
                        HolderRow(holder: h) {
                            Button {
                                withAnimation(Theme.Motion.press) { partner = h }
                            } label: {
                                Text("Trade")
                                    .font(Theme.Fonts.headline)
                                    .foregroundStyle(Theme.pinkInk)
                                    .padding(.horizontal, Theme.Space.l)
                                    .padding(.vertical, Theme.Space.s)
                                    .background(Capsule().fill(Theme.pink))
                            }
                            .buttonStyle(BookPressStyle())
                        }
                    }
                }
            }
            .padding(Theme.Space.l)
        }
    }
}

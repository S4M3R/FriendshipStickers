import SwiftUI

/// Friends who also collect a sticker you have.
struct AlsoCollectingSheet: View {
    let stickerName: String
    let holders: [FriendInventory.Holder]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Space.m) {
                Text("Also collecting")
                    .font(Theme.Fonts.title)
                    .foregroundStyle(Theme.pinkInk)
                Text(stickerName)
                    .font(Theme.Fonts.body)
                    .foregroundStyle(Theme.inkSecondary)
                ForEach(holders) { HolderRow(holder: $0) { EmptyView() } }
            }
            .padding(Theme.Space.l)
        }
        .background(Theme.background.ignoresSafeArea())
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .presentationCornerRadius(Theme.Radius.pack)
    }
}

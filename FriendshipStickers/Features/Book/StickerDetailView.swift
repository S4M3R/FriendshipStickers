import SwiftUI

/// Sheet shown when tapping a sticker in the book: the flippable card on a pink backdrop.
struct StickerDetailView: View {
    let sticker: Sticker
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Theme.background.ignoresSafeArea()

            VStack(spacing: Theme.Space.l) {
                Spacer(minLength: Theme.Space.l)
                StickerCardView(sticker: sticker)
                Text("Tap the card to flip · drag to tilt")
                    .captionStyle()
                    .foregroundStyle(Theme.inkSecondary)
                StickerShareBar(sticker: sticker)
                StickerMapCard(sticker: sticker)
                    .padding(.horizontal, Theme.Space.xl)
                AlsoCollectingRow(sticker: sticker)
                Spacer(minLength: Theme.Space.l)
            }
            .frame(maxWidth: .infinity)

            Button { dismiss() } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.pinkInk)
                    .frame(width: 36, height: 36)
                    .background(Circle().fill(Theme.pink))
            }
            .accessibilityLabel("Close")
            .accessibilityIdentifier("detail.close")
            .padding(Theme.Space.l)
        }
        .presentationDragIndicator(.visible)
        .presentationCornerRadius(Theme.Radius.pack)
    }
}

#if DEBUG
#Preview("Detail") {
    StickerDetailView(sticker: PreviewContainer.sticker(.holo))
        .modelContainer(PreviewContainer.container)
}
#endif

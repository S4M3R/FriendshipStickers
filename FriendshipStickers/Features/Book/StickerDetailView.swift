import SwiftUI

/// Sheet shown when tapping a sticker in the book: the flippable card on a pink backdrop.
struct StickerDetailView: View {
    let sticker: Sticker
    @Environment(\.dismiss) private var dismiss
    @State private var refresher = PlaceRefresher()

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Theme.background.ignoresSafeArea()

            if let info = placeInfo {
                // Place lore makes the sheet tall: scroll (stickers without lore keep the fixed layout).
                ScrollView {
                    VStack(spacing: Theme.Space.l) {
                        Spacer(minLength: Theme.Space.xxl)
                        cardStack
                        PlaceLoreSection(info: info)
                            .padding(.horizontal, Theme.Space.l)
                        AlsoCollectingRow(sticker: sticker)
                    }
                    .padding(.bottom, Theme.Space.xxl)
                    .frame(maxWidth: .infinity)
                }
            } else {
                VStack(spacing: Theme.Space.l) {
                    Spacer(minLength: Theme.Space.l)
                    cardStack
                    AlsoCollectingRow(sticker: sticker)
                    Spacer(minLength: Theme.Space.l)
                }
                .frame(maxWidth: .infinity)
            }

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
        .sensoryFeedback(.success, trigger: refresher.successCount)
        .sensoryFeedback(.error, trigger: refresher.failureCount)
        .presentationDragIndicator(.visible)
        .presentationCornerRadius(Theme.Radius.pack)
    }

    private var placeInfo: PlaceInfo? {
        guard sticker.kind == .place, let info = sticker.placeInfo, info.hasLore else { return nil }
        return info
    }

    @ViewBuilder private var cardStack: some View {
        StickerCardView(sticker: sticker)
        Text("Tap the card to flip · drag to tilt")
            .captionStyle()
            .foregroundStyle(Theme.inkSecondary)
        StickerShareBar(sticker: sticker)
        StickerMapCard(sticker: sticker)
            .padding(.horizontal, Theme.Space.xl)
        if canRefreshPlace {
            PlaceRefreshButton(sticker: sticker, refresher: refresher)
                .padding(.horizontal, Theme.Space.xl)
        }
    }

    /// Stickers in the user's Book (not a friend's hidden catalog original).
    private var canRefreshPlace: Bool { sticker.inBook && !sticker.isCatalog }
}

#if DEBUG
#Preview("Detail") {
    StickerDetailView(sticker: PreviewContainer.sticker(.holo))
        .modelContainer(PreviewContainer.container)
}
#endif

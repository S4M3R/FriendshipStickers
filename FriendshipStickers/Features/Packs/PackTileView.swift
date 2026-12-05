import SwiftUI

/// A section tile: the pack's wrapper art as one cached bitmap (no SceneKit, no motion),
/// with who it's from and the sticker count underneath.
struct PackTileView: View {
    let pack: Pack
    var width: CGFloat = 120

    @Environment(\.displayScale) private var displayScale

    var body: some View {
        VStack(spacing: Theme.Space.xs) {
            art
                .shadow(color: Theme.shadow, radius: 6, y: 4)
            Text(pack.fromFriend)
                .font(Theme.Fonts.headline)
                .foregroundStyle(Theme.pinkInk)
                .lineLimit(1)
            Text("\(pack.stickers.count) sticker\(pack.stickers.count == 1 ? "" : "s")")
                .font(Theme.Fonts.caption)
                .foregroundStyle(Theme.inkSecondary)
        }
        .frame(width: width + Theme.Space.s)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Sticker pack from \(pack.fromFriend), \(pack.stickers.count) stickers")
        .accessibilityAddTraits(.isButton)
    }

    @ViewBuilder private var art: some View {
        if let image = PackArtCache.image(for: pack, width: width, scale: displayScale) {
            Image(uiImage: image)
                .resizable()
                .frame(width: width, height: PackWrapperView.height * width / PackWrapperView.width)
        } else {
            MiniPackView(pack: pack, width: width, showsShadow: false)
        }
    }
}

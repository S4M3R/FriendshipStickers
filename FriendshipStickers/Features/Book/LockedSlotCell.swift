import SwiftUI

/// A sticker you still need: its flat, faded silhouette on a dashed album slot, with a "?".
/// No name (that's the surprise). Static and cheap: one template image, no effects.
struct LockedSlotCell: View {
    let original: Sticker
    let number: Int

    var body: some View {
        let image = StickerImageCache.image(for: original, pointSize: 96)
        VStack(spacing: Theme.Space.xs) {
            ZStack {
                RoundedRectangle(cornerRadius: Theme.Radius.button, style: .continuous)
                    .fill(Theme.pinkMist.opacity(0.7))
                    .overlay {
                        RoundedRectangle(cornerRadius: Theme.Radius.button, style: .continuous)
                            .strokeBorder(Theme.pinkDeep.opacity(0.35), style: StrokeStyle(lineWidth: 1.5, dash: [5, 4]))
                    }
                Group {
                    if let image {
                        Image(uiImage: image).renderingMode(.template).resizable().scaledToFit()
                    } else {
                        Circle()
                    }
                }
                .foregroundStyle(Theme.pinkDeep.opacity(0.28))
                .padding(Theme.Space.s)
                Text("?")
                    .font(Theme.Fonts.display)
                    .foregroundStyle(Theme.stickerBorder)
                    .shadow(color: Theme.shadow, radius: 3, y: 2)
            }
            .frame(width: 96, height: 96)
            .overlay(alignment: .topLeading) { BookSlotNumber(number: number, filled: false) }
            .overlay(alignment: .topTrailing) { SpareSwapBadge(key: original.id) }
            .padding(.top, Theme.Space.s)
            Text("Missing")
                .font(Theme.Fonts.caption)
                .foregroundStyle(Theme.inkSecondary)
        }
        .frame(maxWidth: .infinity)
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Missing sticker number \(number)")
    }
}

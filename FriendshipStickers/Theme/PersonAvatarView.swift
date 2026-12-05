import SwiftUI

/// Profile picture. Plain photos/initials: round with a white sticker border.
/// Stickerized avatars (transparent die-cut PNG): drawn whole as a sticker with pink shadow and
/// a static gloss, so the white border isn't clipped. Static (safe in grids).
struct PersonAvatarView: View {
    let image: UIImage?
    var size: CGFloat = 28
    /// Nil = auto-detect (`AvatarStickerTag`, set by `Friend.avatarImage`).
    var isSticker: Bool? = nil

    private var rendersAsSticker: Bool {
        guard let image else { return false }
        return isSticker ?? AvatarStickerTag.isSticker(image)
    }

    var body: some View {
        if rendersAsSticker, let image {
            stickerBody(image)
        } else {
            circleBody
        }
    }

    private func stickerBody(_ image: UIImage) -> some View {
        let shape = Image(uiImage: image).resizable().scaledToFit()
        return shape
            .overlay {
                // Static gloss: white highlight top-left fading out by the middle, masked to the sticker.
                LinearGradient(stops: [
                    .init(color: Theme.stickerBorder.opacity(0.45), location: 0),
                    .init(color: .clear, location: 0.5),
                ], startPoint: .topLeading, endPoint: .bottomTrailing)
                    .mask(shape)
                    .allowsHitTesting(false)
            }
            // Die-cut stickers read smaller than a filled circle; let them bleed a little.
            .frame(width: size * 1.15, height: size * 1.15)
            .frame(width: size, height: size)
            .shadow(color: Theme.shadow, radius: max(2, size * 0.1), y: size * 0.06)
            .accessibilityHidden(true)
    }

    private var circleBody: some View {
        Group {
            if let image {
                Image(uiImage: image).resizable().scaledToFill()
            } else {
                Theme.pink.overlay {
                    Image(systemName: "person.fill")
                        .font(.system(size: size * 0.45, weight: .bold, design: .rounded))
                        .foregroundStyle(Theme.pinkInk)
                }
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .overlay(Circle().strokeBorder(Theme.stickerBorder, lineWidth: max(1.5, size * 0.07)))
        .shadow(color: Theme.shadow, radius: size * 0.12, y: size * 0.06)
        .accessibilityHidden(true)
    }
}

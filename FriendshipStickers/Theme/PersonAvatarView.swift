import SwiftUI

/// Round profile picture with a white sticker border. Static (safe in grids).
struct PersonAvatarView: View {
    let image: UIImage?
    var size: CGFloat = 28

    var body: some View {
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

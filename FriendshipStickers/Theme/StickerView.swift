import SwiftUI

/// Shared sticker rendering: image + pink shadow + gloss + holo foil for shiny rarities.
/// Owned by the Reveal/Book track; other tracks use it, don't edit it.
struct StickerView: View {
    let sticker: Sticker
    var size: CGFloat = 160

    var body: some View {
        Group {
            if let img = sticker.uiImage {
                Image(uiImage: img).resizable().scaledToFit()
            } else {
                Circle().fill(Theme.pink)
                    .overlay(Image(systemName: sticker.kind.symbol).font(.largeTitle).foregroundStyle(Theme.pinkInk))
            }
        }
        .frame(width: size, height: size)
        .shadow(color: Theme.shadow, radius: 8, y: 6)
    }
}

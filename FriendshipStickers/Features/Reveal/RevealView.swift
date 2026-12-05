import SwiftUI

/// PLACEHOLDER — owned by the Reveal/Book track.
/// Contract: shows the peel/drop reveal for a freshly made sticker; calls onDone when user continues.
struct RevealView: View {
    let sticker: Sticker
    var onDone: () -> Void

    var body: some View {
        VStack(spacing: Theme.Space.xl) {
            StickerView(sticker: sticker, size: 260)
            Text(sticker.name).font(Theme.Fonts.display).foregroundStyle(Theme.pinkInk)
            Button("Add to book", action: onDone).buttonStyle(PinkButtonStyle()).padding()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.background)
    }
}

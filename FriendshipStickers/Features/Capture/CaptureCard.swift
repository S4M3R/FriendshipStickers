import SwiftUI

/// The captured photo in flight: full-bleed when frozen, a white-bordered sticker card once landed.
/// Its frame is driven by `matchedGeometryEffect` (`fullID` -> `slotID`) in `CaptureView`.
struct CaptureCard: View {
    static let fullID = "captureCard.full"
    static let slotID = "captureCard.slot"
    static let slotSize = CGSize(width: 170, height: 214)

    let image: UIImage
    /// false: full screen, no border. true: card with thick white sticker border + shadow.
    let isCard: Bool

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: isCard ? Theme.Radius.card : 0, style: .continuous)
        Color.clear
            .overlay(
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            )
            .clipShape(shape)
            .overlay(shape.strokeBorder(Theme.stickerBorder, lineWidth: isCard ? 9 : 0))
            .shadow(color: isCard ? Theme.shadow : .clear, radius: 10, y: 8)
            .accessibilityHidden(true)
    }
}

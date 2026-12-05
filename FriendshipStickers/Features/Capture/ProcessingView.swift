import SwiftUI

/// "Make sticker" processing state: the captured photo sits as a slightly tilted sticker card on a
/// static soft pink shadow, gently breathing with a shine sliding across (see `CaptureCard`), above
/// the crossfading stage title and hopping dots. Deliberately cheap: no clocks, 3D or motion.
struct ProcessingView: View {
    var photo: UIImage?
    var stage: String
    /// When set, the photo is drawn by the caller (the flying capture card) and this view only
    /// reserves its landing slot via `matchedGeometryEffect(id: CaptureCard.slotID, in:)`.
    var cardSlot: Namespace.ID? = nil
    /// Stops the loops (the reveal covers this screen; no point rendering it).
    var isPaused = false

    static let tilt: Double = -4

    var body: some View {
        VStack(spacing: Theme.Space.xxl) {
            ZStack {
                // Static shadow: rendered once, never animated.
                RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous)
                    .fill(Theme.pinkDeep.opacity(0.45))
                    .frame(width: CaptureCard.slotSize.width, height: CaptureCard.slotSize.height)
                    .blur(radius: 14)
                    .offset(y: 12)
                    .rotationEffect(.degrees(Self.tilt))

                if let cardSlot {
                    Color.clear
                        .frame(width: CaptureCard.slotSize.width, height: CaptureCard.slotSize.height)
                        .matchedGeometryEffect(id: CaptureCard.slotID, in: cardSlot)
                } else if let photo {
                    CaptureCard(image: photo, isCard: true, isPaused: isPaused)
                        .frame(width: CaptureCard.slotSize.width, height: CaptureCard.slotSize.height)
                        .rotationEffect(.degrees(Self.tilt))
                }
            }
            .frame(width: 300, height: 300)

            VStack(spacing: Theme.Space.s) {
                Text(stage)
                    .font(Theme.Fonts.title)
                    .foregroundStyle(Theme.pinkInk)
                    .multilineTextAlignment(.center)
                    .contentTransition(.opacity)
                    .animation(.easeInOut(duration: 0.3), value: stage)
                ProcessingDots(isPaused: isPaused)
                Text("Hold tight, this takes a few seconds")
                    .font(Theme.Fonts.body)
                    .foregroundStyle(Theme.inkSecondary)
            }
        }
        .padding(Theme.Space.l)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

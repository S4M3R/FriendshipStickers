import SwiftUI

/// "Make sticker" processing state: the captured photo floats as a physical card (perspective sway,
/// device tilt, thickness, raking gloss) over a breathing glow and contact shadow, while a holo scan
/// sweeps it and its die-cut line breathes. Reduce Motion: still card, soft holo fade.
struct ProcessingView: View {
    var photo: UIImage?
    var stage: String
    /// When set, the photo is drawn by the caller (the flying capture card) and this view only
    /// reserves its landing slot via `matchedGeometryEffect(id: CaptureCard.slotID, in:)`.
    var cardSlot: Namespace.ID? = nil
    /// Stops every clock-driven effect (the reveal covers this screen; no point rendering it).
    var isPaused = false

    @State private var startedAt: Date?

    var body: some View {
        VStack(spacing: Theme.Space.xxl) {
            ZStack {
                ProcessingStage(cardSize: CaptureCard.slotSize, startedAt: startedAt, isPaused: isPaused)

                if let cardSlot {
                    Color.clear
                        .frame(width: CaptureCard.slotSize.width, height: CaptureCard.slotSize.height)
                        .matchedGeometryEffect(id: CaptureCard.slotID, in: cardSlot)
                } else if let photo {
                    CaptureCard(image: photo, isCard: true, isPaused: isPaused)
                        .frame(width: CaptureCard.slotSize.width, height: CaptureCard.slotSize.height)
                        .rotationEffect(.degrees(-6))
                }
            }
            .frame(width: 300, height: 320)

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
        .onAppear {
            startedAt = .now
            MotionManager.shared.start()
        }
        .onDisappear { MotionManager.shared.stop() }
    }
}

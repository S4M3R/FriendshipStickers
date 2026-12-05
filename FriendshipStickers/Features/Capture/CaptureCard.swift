import SwiftUI

/// The captured photo in flight: full-bleed when frozen, a white-bordered sticker card once landed.
/// Its frame is driven by `matchedGeometryEffect` (`fullID` -> `slotID`) in `CaptureView`.
///
/// Once it's a card it gently "breathes" (scale + a couple degrees of rotation) while a soft white
/// shine slides across it. Both are plain implicit animations on GPU-cheap transforms (no per-frame
/// clock, no 3D, no blend modes or animated blurs). Reduce Motion: a still card.
struct CaptureCard: View {
    static let fullID = "captureCard.full"
    static let slotID = "captureCard.slot"
    static let slotSize = CGSize(width: 170, height: 214)

    let image: UIImage
    /// false: full screen, no border. true: card with thick white sticker border.
    let isCard: Bool
    /// Stops the loops (e.g. while the reveal covers the processing screen).
    var isPaused = false

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var breathe = false
    @State private var shine = false

    private let borderWidth: CGFloat = 9

    private var isAnimating: Bool { isCard && !isPaused && !reduceMotion }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: isCard ? Theme.Radius.card : 0, style: .continuous)

        Color.clear
            .overlay(Image(uiImage: image).resizable().scaledToFill())
            .overlay { if isCard && !reduceMotion { shineBand } }
            .clipShape(shape)
            .overlay(shape.strokeBorder(Theme.stickerBorder, lineWidth: isCard ? borderWidth : 0))
            .scaleEffect(breathe ? 1.03 : 1)
            .rotationEffect(.degrees(breathe ? 2 : 0))
            .animation(breathe ? .easeInOut(duration: 1.6).repeatForever(autoreverses: true) : nil,
                       value: breathe)
            .accessibilityHidden(true)
            .onAppear { update(isAnimating) }
            .onChange(of: isAnimating) { _, on in update(on) }
    }

    /// A narrow white -> clear diagonal band; only its offset animates.
    private var shineBand: some View {
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height
            LinearGradient(stops: [
                .init(color: Theme.stickerBorder.opacity(0), location: 0),
                .init(color: Theme.stickerBorder.opacity(0.35), location: 0.5),
                .init(color: Theme.stickerBorder.opacity(0), location: 1),
            ], startPoint: .leading, endPoint: .trailing)
            .frame(width: w * 0.3, height: h * 1.6)
            .rotationEffect(.degrees(20))
            // Travels well past both edges so each 2.2s loop has a quiet gap between passes.
            .offset(x: shine ? w * 1.8 : -w * 1.1, y: -h * 0.3)
            .animation(shine ? .linear(duration: 2.2).repeatForever(autoreverses: false) : nil,
                       value: shine)
        }
        .allowsHitTesting(false)
    }

    private func update(_ on: Bool) {
        guard on != breathe else { return }
        if on {
            // Let the landing spring finish before starting the loops.
            Task {
                try? await Task.sleep(for: .milliseconds(650))
                guard isAnimating else { return }
                breathe = true
                shine = true
            }
        } else {
            breathe = false
            shine = false
        }
    }
}

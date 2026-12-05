import SwiftUI

/// "Make sticker" processing state: pulsing pink blob + rotating sparkle (easeInOut 1.2s, repeating).
struct ProcessingView: View {
    var photo: UIImage?
    var stage: String
    /// When set, the photo is drawn by the caller (the flying capture card) and this view only
    /// reserves its landing slot via `matchedGeometryEffect(id: CaptureCard.slotID, in:)`.
    var cardSlot: Namespace.ID? = nil

    @State private var pulse = false
    @State private var spin = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: Theme.Space.xxl) {
            ZStack {
                Circle()
                    .fill(Theme.pink.opacity(0.35))
                    .frame(width: 260, height: 260)
                    .scaleEffect(reduceMotion ? 1 : (pulse ? 1.08 : 0.9))
                    .blur(radius: 18)
                Circle()
                    .fill(Theme.pink)
                    .frame(width: 200, height: 200)
                    .scaleEffect(reduceMotion ? 1 : (pulse ? 1.0 : 0.88))
                    .shadow(color: Theme.shadow, radius: 8, y: 6)

                if let cardSlot {
                    Color.clear
                        .frame(width: CaptureCard.slotSize.width, height: CaptureCard.slotSize.height)
                        .matchedGeometryEffect(id: CaptureCard.slotID, in: cardSlot)
                } else if let photo {
                    Image(uiImage: photo)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 150, height: 150)
                        .clipShape(Circle())
                        .overlay(Circle().stroke(Theme.stickerBorder, lineWidth: 6))
                        .opacity(pulse ? 1 : 0.75)
                }

                Image(systemName: "sparkles")
                    .font(.system(size: 44, weight: .bold))
                    .foregroundStyle(Theme.pinkDeep)
                    .offset(x: 96, y: -96)
                    .rotationEffect(.degrees(spin ? 360 : 0))
                    .opacity(pulse ? 1 : 0.6)
            }
            .frame(width: 300, height: 300)

            VStack(spacing: Theme.Space.s) {
                Text(stage)
                    .font(Theme.Fonts.title)
                    .foregroundStyle(Theme.pinkInk)
                    .multilineTextAlignment(.center)
                    .contentTransition(.opacity)
                    .animation(.easeInOut(duration: 0.3), value: stage)
                Text("Hold tight, this takes a few seconds")
                    .font(Theme.Fonts.body)
                    .foregroundStyle(Theme.inkSecondary)
            }
        }
        .padding(Theme.Space.l)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onAppear {
            // Reduce Motion: scale/rotation are disabled above, only the opacity fade pulses.
            withAnimation(.easeInOut(duration: 1.2).repeatForever(autoreverses: true)) { pulse = true }
            if !reduceMotion {
                withAnimation(.linear(duration: 4).repeatForever(autoreverses: false)) { spin = true }
            }
        }
    }
}

import SwiftUI

/// A card dealt from a pack. Face-down shows the branded `CardBackView`; face-up shows the
/// sticker in a recessed art window, name and rarity. Flips as a physical card (`FlipView`):
/// thickness, lift, raking light. `spins` adds whole extra turns to the reveal (rarest card).
/// Follows device tilt so gloss and foil move with the phone.
struct PackCardView: View {
    static let width: CGFloat = 118
    static let height: CGFloat = 170

    let sticker: Sticker
    var faceUp: Bool
    var spins: Int = 0

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private let motion = MotionManager.shared

    private var radius: CGFloat { Theme.Radius.card * 0.75 }

    var body: some View {
        FlipView(angle: faceUp ? 180 + 360 * Double(spins) : 0,
                 tilt: motion.isActive && !reduceMotion
                    ? CGSize(width: motion.tilt.width * 0.6, height: motion.tilt.height * 0.6) : .zero,
                 cornerRadius: radius, thickness: 3) {
            CardBackView(cornerRadius: radius)
        } back: {
            front
        }
        .frame(width: Self.width, height: Self.height)
        .onAppear { motion.start() }
        .onDisappear { motion.stop() }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(faceUp ? "\(sticker.name), \(sticker.rarity.label)" : "Face-down card")
    }

    private var front: some View {
        let rarity = sticker.rarity
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        return VStack(spacing: Theme.Space.xs) {
            artWindow(rarity)
            Text(sticker.name)
                .font(Theme.Fonts.headline)
                .foregroundStyle(Theme.pinkInk)
                .multilineTextAlignment(.center)
                .lineLimit(2).minimumScaleFactor(0.65)
                .padding(.horizontal, Theme.Space.xs)
            Spacer(minLength: 0)
            rarityCapsule(rarity)
        }
        .padding(Theme.Space.s)
        .modifier(CardSurface(fill: Theme.pinkMist, cornerRadius: radius))
        .overlay {
            if rarity.isShiny {
                HoloShimmer(intensity: rarity == .legendary ? 0.3 : 0.22)
                    .blendMode(.overlay)
                    .clipShape(shape)
            }
        }
        .overlay(shape.strokeBorder(rarity == .common ? AnyShapeStyle(Theme.stickerBorder) : Theme.rarityStyle(rarity),
                                    lineWidth: rarity == .legendary ? 5 : 4))
    }

    /// Sticker sitting in a printed, slightly recessed window.
    private func artWindow(_ rarity: Rarity) -> some View {
        let window = RoundedRectangle(cornerRadius: Theme.Radius.chip, style: .continuous)
        return StickerView(sticker: sticker, size: 70)
            .frame(maxWidth: .infinity)
            .frame(height: 84)
            .background {
                window
                    .fill(RadialGradient(colors: [Theme.pinkMist, rarity == .rare ? Theme.rareBlue.opacity(0.5) : Theme.pink],
                                         center: .center, startRadius: 4, endRadius: 70))
                    .overlay { Sunburst(rays: 18).opacity(0.25).clipShape(window) }
            }
            .overlay {
                window.strokeBorder(
                    LinearGradient(colors: [Theme.pinkInk.opacity(0.35), Theme.stickerBorder.opacity(0.9)],
                                   startPoint: .top, endPoint: .bottom),
                    lineWidth: 1.5)
            }
    }

    @ViewBuilder
    private func rarityCapsule(_ rarity: Rarity) -> some View {
        let label = Text(rarity.label)
            .font(Theme.Fonts.caption).textCase(.uppercase).tracking(1)
            .foregroundStyle(Theme.pinkInk)
            .padding(.horizontal, Theme.Space.s).padding(.vertical, 3)
        if rarity == .holo {
            label.background(Capsule().fill(LinearGradient(colors: Theme.holoColors,
                                                           startPoint: .leading, endPoint: .trailing)))
        } else {
            label.background(Capsule().fill(rarity.color))
        }
    }
}

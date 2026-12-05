import SwiftUI

/// Capsule rarity badge (caption style). Holo = rainbow, Legendary = gold.
struct RarityBadge: View {
    let rarity: Rarity

    var body: some View {
        HStack(spacing: Theme.Space.xs) {
            if rarity.isShiny {
                Image(systemName: rarity == .legendary ? "crown.fill" : "sparkles")
                    .font(.system(size: 11, weight: .bold))
            }
            Text(rarity.label).captionStyle()
        }
        .foregroundStyle(Theme.pinkInk)
        .padding(.horizontal, Theme.Space.m)
        .padding(.vertical, Theme.Space.xs + 2)
        .background(Capsule().fill(Theme.rarityStyle(rarity)))
        .overlay(Capsule().strokeBorder(Theme.stickerBorder.opacity(0.8), lineWidth: 1.5))
        .shadow(color: Theme.shadow, radius: 4, y: 2)
        .accessibilityLabel("\(rarity.label) rarity")
    }
}

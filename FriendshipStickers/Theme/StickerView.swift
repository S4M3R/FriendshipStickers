import SwiftUI

/// Shared sticker rendering used by the Book, Reveal and Packs:
/// image + pink drop shadow + gloss highlight (masked to the sticker's alpha) +
/// rarity treatment: rare = gloss sweep, holo = tilt-reactive foil, legendary = gold ring + foil + sparkles.
/// Owned by the Reveal/Book track; other tracks use it, don't edit it.
struct StickerView: View {
    let sticker: Sticker
    var size: CGFloat = 160
    /// Optional explicit tilt (-1...1 per axis), e.g. from a drag. nil = device motion / idle sweep.
    var tilt: CGSize? = nil
    /// Set false to render a plain sticker (no animated foil/sparkles), e.g. tiny thumbnails.
    var showsEffects: Bool = true
    /// Set false for grids: rarity effects are drawn as a still frame (no device motion, no
    /// per-frame timelines), so dozens of cells cost nothing while idle.
    var animatesEffects: Bool = true
    /// Set true to draw the sticker as if common (no foil, gold ring or sparkles) so a freshly
    /// made sticker doesn't give its secret rarity away before it's pulled from a pack.
    var hidesRarity: Bool = false

    init(sticker: Sticker, size: CGFloat = 160, tilt: CGSize? = nil, showsEffects: Bool = true,
         animatesEffects: Bool = true, hidesRarity: Bool = false) {
        self.hidesRarity = hidesRarity
        self.sticker = sticker
        self.size = size
        self.tilt = tilt
        self.showsEffects = showsEffects
        self.animatesEffects = animatesEffects
    }

    var body: some View {
        // Decoded at (roughly) display size, not the stored 1-2k px PNG.
        let image = StickerImageCache.image(for: sticker, pointSize: size)
        let rarity: Rarity = hidesRarity ? .common : sticker.rarity

        art(image)
            .overlay { gloss.mask { silhouette(image) }.allowsHitTesting(false) }
            .overlay {
                if showsEffects && animatesEffects && rarity == .rare {
                    GlossSweep().mask { silhouette(image) }
                }
            }
            .overlay {
                if showsEffects && rarity.isShiny {
                    HoloShimmer(tilt: tilt, intensity: rarity == .legendary ? 0.55 : 0.5, isStatic: !animatesEffects)
                        .mask { silhouette(image) }
                }
            }
            .background {
                if rarity == .legendary {
                    silhouetteTemplate(image)
                        .foregroundStyle(Theme.goldRing)
                        .scaleEffect(1.07)
                        .shadow(color: Theme.legendaryGold.opacity(0.6), radius: size * 0.05)
                }
            }
            .frame(width: size, height: size)
            .shadow(color: Theme.shadow, radius: 8, y: 6)
            .overlay {
                if showsEffects && rarity == .legendary {
                    SparkleField(size: size, animates: animatesEffects)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(hidesRarity ? "\(sticker.name) sticker" : "\(sticker.name), \(rarity.label) sticker")
    }

    // MARK: Layers

    @ViewBuilder
    private func art(_ image: UIImage?) -> some View {
        if let image {
            Image(uiImage: image).resizable().interpolation(.high).scaledToFit()
        } else {
            Circle()
                .fill(Theme.pink)
                .overlay(Circle().strokeBorder(Theme.stickerBorder, lineWidth: size * 0.04))
                .overlay(
                    Image(systemName: sticker.kind.symbol)
                        .font(.system(size: size * 0.3, weight: .bold, design: .rounded))
                        .foregroundStyle(Theme.pinkInk)
                )
        }
    }

    /// Alpha-only shape used as a mask.
    @ViewBuilder
    private func silhouette(_ image: UIImage?) -> some View {
        if let image {
            Image(uiImage: image).resizable().scaledToFit()
        } else {
            Circle()
        }
    }

    /// Tintable silhouette (for the legendary gold ring).
    @ViewBuilder
    private func silhouetteTemplate(_ image: UIImage?) -> some View {
        if let image {
            Image(uiImage: image).renderingMode(.template).resizable().scaledToFit()
        } else {
            Circle()
        }
    }

    private var gloss: some View {
        LinearGradient(stops: [
            .init(color: Theme.stickerBorder.opacity(0.45), location: 0),
            .init(color: Theme.stickerBorder.opacity(0.0), location: 0.5),
        ], startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}

#if DEBUG
#Preview("Sticker rarities") {
    let stickers = PreviewContainer.oneOfEachRarity()
    return ScrollView {
        VStack(spacing: Theme.Space.xxl) {
            ForEach(stickers) { s in
                VStack {
                    StickerView(sticker: s, size: 180)
                    Text(s.rarity.label).captionStyle().foregroundStyle(Theme.pinkInk)
                }
            }
        }
        .padding(.vertical, Theme.Space.xxl)
        .frame(maxWidth: .infinity)
    }
    .background(Theme.background)
    .modelContainer(PreviewContainer.container)
}
#endif

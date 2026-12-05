import SwiftUI

/// A card dealt from a pack. Face-down shows a pink patterned back; face-up shows
/// StickerView + name + rarity capsule. Flips on Y (crossfade under Reduce Motion).
struct PackCardView: View {
    static let width: CGFloat = 118
    static let height: CGFloat = 170

    let sticker: Sticker
    var faceUp: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Group {
            if reduceMotion {
                ZStack {
                    back.opacity(faceUp ? 0 : 1)
                    front.opacity(faceUp ? 1 : 0)
                }
            } else {
                Color.clear
                    .modifier(FlipFaces(angle: faceUp ? 180 : 0, front: AnyView(front), back: AnyView(back)))
            }
        }
        .frame(width: Self.width, height: Self.height)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(faceUp ? "\(sticker.name), \(sticker.rarity.label)" : "Face-down card")
    }

    private var cardShape: RoundedRectangle {
        RoundedRectangle(cornerRadius: Theme.Radius.card * 0.75, style: .continuous)
    }

    // MARK: Faces

    private var back: some View {
        cardShape
            .fill(LinearGradient(colors: [Theme.pink, Theme.pinkDeep], startPoint: .top, endPoint: .bottom))
            .overlay {
                // Logo-ish repeating pattern
                VStack(spacing: Theme.Space.m) {
                    ForEach(0..<6, id: \.self) { row in
                        HStack(spacing: Theme.Space.m) {
                            ForEach(0..<5, id: \.self) { col in
                                Image(systemName: (row + col).isMultiple(of: 2) ? "heart.fill" : "sparkle")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundStyle(Theme.pinkMist.opacity(0.45))
                            }
                        }
                        .offset(x: row.isMultiple(of: 2) ? 0 : 10)
                    }
                }
                .clipShape(cardShape)
            }
            .overlay {
                ZStack {
                    Circle().fill(Theme.pinkMist).frame(width: 54, height: 54)
                    Image(systemName: "sparkles")
                        .font(.system(size: 24, weight: .heavy))
                        .foregroundStyle(Theme.pinkDeep)
                }
                .shadow(color: Theme.shadow, radius: 4, y: 2)
            }
            .overlay { cardShape.strokeBorder(Theme.stickerBorder, lineWidth: 4) }
    }

    private var front: some View {
        let rarity = sticker.rarity
        return VStack(spacing: Theme.Space.xs) {
            StickerView(sticker: sticker, size: 78)
                .padding(.top, Theme.Space.s)
            Spacer(minLength: 0)
            Text(sticker.name)
                .font(Theme.Fonts.headline)
                .foregroundStyle(Theme.pinkInk)
                .multilineTextAlignment(.center)
                .lineLimit(2).minimumScaleFactor(0.7)
                .padding(.horizontal, Theme.Space.s)
            rarityCapsule(rarity)
                .padding(.bottom, Theme.Space.s)
        }
        .frame(width: Self.width, height: Self.height)
        .background(cardShape.fill(Theme.pinkMist))
        .overlay {
            if rarity.isShiny {
                cardShape
                    .fill(AngularGradient(colors: Theme.holoColors, center: .center))
                    .blendMode(.overlay)
                    .opacity(0.45)
                    .allowsHitTesting(false)
            }
        }
        .overlay {
            cardShape.strokeBorder(rarity == .common ? Theme.stickerBorder : rarity.color,
                                   lineWidth: rarity == .legendary ? 5 : 4)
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

/// Animatable Y-flip that swaps faces at 90°.
private struct FlipFaces: ViewModifier, Animatable {
    var angle: Double
    let front: AnyView
    let back: AnyView

    var animatableData: Double {
        get { angle }
        set { angle = newValue }
    }

    func body(content: Content) -> some View {
        ZStack {
            if angle < 90 {
                back
            } else {
                front.rotation3DEffect(.degrees(180), axis: (x: 0, y: 1, z: 0))
            }
        }
        .rotation3DEffect(.degrees(angle), axis: (x: 0, y: 1, z: 0), perspective: 0.5)
    }
}

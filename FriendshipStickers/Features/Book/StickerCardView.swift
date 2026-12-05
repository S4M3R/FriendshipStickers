import SwiftUI

/// Full collectible card for a sticker. Front: sticker, name, rarity, flavor, credits.
/// Back: stats as pink bars + the story. Tap (or the Flip button) flips it; drag tilts it,
/// which also steers the holo foil on shiny stickers. Reusable by the Packs flow.
struct StickerCardView: View {
    let sticker: Sticker
    var width: CGFloat = 320
    var showsFlipButton: Bool = true

    init(sticker: Sticker, width: CGFloat = 320, showsFlipButton: Bool = true) {
        self.sticker = sticker
        self.width = width
        self.showsFlipButton = showsFlipButton
    }

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var flipped = false
    @State private var flipTick = 0
    @State private var drag: CGSize = .zero
    @State private var dragging = false

    private var height: CGFloat { width * 1.42 }

    /// Drag translated into -1...1 tilt.
    private var dragTilt: CGSize {
        CGSize(width: max(-1, min(1, drag.width / 120)), height: max(-1, min(1, drag.height / 120)))
    }

    var body: some View {
        VStack(spacing: Theme.Space.l) {
            FlipView(angle: flipped ? 180 : 0) {
                front
            } back: {
                back
            }
            .frame(width: width, height: height)
            .rotation3DEffect(.degrees(Double(-dragTilt.height) * 10), axis: (x: 1, y: 0, z: 0), perspective: 0.5)
            .rotation3DEffect(.degrees(Double(dragTilt.width) * 10 * (flipped ? -1 : 1)),
                              axis: (x: 0, y: 1, z: 0), perspective: 0.5)
            .contentShape(RoundedRectangle(cornerRadius: Theme.Radius.card))
            .onTapGesture(perform: flip)
            .simultaneousGesture(
                DragGesture(minimumDistance: 6)
                    .onChanged { value in
                        guard !reduceMotion else { return }
                        dragging = true
                        withAnimation(.interactiveSpring) { drag = value.translation }
                    }
                    .onEnded { _ in
                        dragging = false
                        withAnimation(Theme.Motion.drop) { drag = .zero }
                    }
            )
            .accessibilityElement(children: .contain)
            .accessibilityAction(named: flipped ? "Show front" : "Show stats", flip)

            if showsFlipButton {
                Button(action: flip) {
                    Label(flipped ? "Front" : "Stats & story",
                          systemImage: "arrow.triangle.2.circlepath")
                        .font(Theme.Fonts.headline)
                        .foregroundStyle(Theme.pinkInk)
                        .padding(.horizontal, Theme.Space.xl)
                        .padding(.vertical, Theme.Space.m)
                        .background(Capsule().fill(Theme.pink))
                        .shadow(color: Theme.shadow, radius: 6, y: 4)
                }
                .buttonStyle(.plain)
            }
        }
        .sensoryFeedback(.selection, trigger: flipTick)
    }

    private func flip() {
        flipTick += 1
        if reduceMotion {
            withAnimation(.easeInOut(duration: 0.2)) { flipped.toggle() }
        } else {
            withAnimation(Theme.Motion.flip) { flipped.toggle() }
        }
    }

    // MARK: Faces

    private var front: some View {
        VStack(spacing: Theme.Space.m) {
            StickerView(sticker: sticker, size: width * 0.62, tilt: dragging ? dragTilt : nil)
                .padding(.top, Theme.Space.s)
            Text(sticker.name)
                .font(Theme.Fonts.title)
                .foregroundStyle(Theme.pinkInk)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.7)
            RarityBadge(rarity: sticker.rarity)
            Text(sticker.flavor)
                .font(Theme.Fonts.flavor)
                .foregroundStyle(Theme.inkSecondary)
                .multilineTextAlignment(.center)
                .lineLimit(3)
                .minimumScaleFactor(0.8)
            Spacer(minLength: 0)
            credits
        }
        .padding(Theme.Space.xl)
        .modifier(CardFace(rarity: sticker.rarity, tilt: dragging ? dragTilt : nil))
    }

    private var back: some View {
        VStack(alignment: .leading, spacing: Theme.Space.l) {
            HStack {
                Text("Stats")
                    .font(Theme.Fonts.title)
                    .foregroundStyle(Theme.pinkInk)
                Spacer()
                RarityBadge(rarity: sticker.rarity)
            }
            if sticker.stats.isEmpty {
                Text("No stats yet").font(Theme.Fonts.body).foregroundStyle(Theme.inkSecondary)
            } else {
                StatBarsView(stats: sticker.stats, filled: flipped)
            }
            Rectangle().fill(Theme.pink).frame(height: 2).clipShape(Capsule())
            VStack(alignment: .leading, spacing: Theme.Space.s) {
                Text(sticker.kind == .place ? "The place" : "The story")
                    .captionStyle()
                    .foregroundStyle(Theme.pinkDeep)
                Text(sticker.story.isEmpty ? sticker.flavor : sticker.story)
                    .font(Theme.Fonts.body)
                    .foregroundStyle(Theme.ink)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
            HStack(alignment: .bottom) {
                credits
                Spacer()
                StickerView(sticker: sticker, size: 56, showsEffects: false)
                    .rotationEffect(.degrees(-8))
            }
        }
        .padding(Theme.Space.xl)
        .modifier(CardFace(rarity: sticker.rarity, tilt: nil))
    }

    private var credits: some View {
        VStack(alignment: sideAlignment, spacing: 2) {
            Label(sticker.kind.label, systemImage: sticker.kind.symbol)
                .font(Theme.Fonts.caption)
                .foregroundStyle(Theme.pinkDeep)
            Text("by \(sticker.createdBy) · \(sticker.createdAt.formatted(date: .abbreviated, time: .omitted))")
                .font(Theme.Fonts.caption)
                .foregroundStyle(Theme.inkSecondary)
        }
    }

    private var sideAlignment: HorizontalAlignment { .leading }
}

/// pinkMist card surface with rarity border, pink shadow and (for shiny) a faint holo sheen.
private struct CardFace: ViewModifier {
    let rarity: Rarity
    let tilt: CGSize?

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous)
        content
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(shape.fill(Theme.pinkMist))
            .overlay {
                if rarity.isShiny {
                    HoloShimmer(tilt: tilt, intensity: 0.16)
                        .clipShape(shape)
                        .allowsHitTesting(false)
                }
            }
            .overlay(shape.strokeBorder(Theme.rarityStyle(rarity), lineWidth: rarity == .common ? 3 : 5))
            .overlay(shape.inset(by: 6).strokeBorder(Theme.stickerBorder, lineWidth: 1.5))
            .shadow(color: Theme.shadow, radius: 14, y: 10)
    }
}

#if DEBUG
#Preview("Card – legendary") {
    StickerCardView(sticker: PreviewContainer.sticker(.legendary))
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.background)
        .modelContainer(PreviewContainer.container)
}

#Preview("Card – rare") {
    StickerCardView(sticker: PreviewContainer.sticker(.rare))
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.background)
        .modelContainer(PreviewContainer.container)
}
#endif

import SwiftUI

/// Full collectible card for a sticker, built to feel like a physical trading card.
/// Front: sticker in a recessed art window, name, rarity, flavor, credits.
/// Back: a printed stats card (header, recessed stat panel, story, card number, watermark).
///
/// Interaction: tap (or the button) flips; **drag sideways to spin it with your finger**,
/// release and it snaps to the nearest side with momentum; drag up/down to tip it.
/// When idle it follows device tilt so the gloss and holo move with the phone.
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
    /// Resting angle, always a multiple of 180.
    @State private var angle: Double = 0
    /// Live spin while the finger is down.
    @State private var dragAngle: Double = 0
    @State private var dragPitch: CGFloat = 0
    @State private var dragging = false
    @State private var flipTick = 0
    private let motion = MotionManager.shared

    private var height: CGFloat { width * 1.42 }
    private var flipped: Bool { Int((angle / 180).rounded()).isMultiple(of: 2) == false }
    /// Degrees of spin per point dragged.
    private let spinPerPoint = 0.6

    /// Drag tilt only. Device tilt is applied inside `FlipView` (`deviceTilt:`) so motion
    /// updates don't re-run this whole body (faces, stats decode, date formatting) at 60Hz.
    private var tilt: CGSize {
        dragging ? CGSize(width: 0, height: dragPitch) : .zero
    }

    var body: some View {
        VStack(spacing: Theme.Space.l) {
            FlipView(angle: angle + dragAngle, tilt: tilt, thickness: 5, deviceTilt: dragging ? nil : 0.7) {
                front
            } back: {
                back
            }
            .frame(width: width, height: height)
            .contentShape(RoundedRectangle(cornerRadius: Theme.Radius.card))
            .onTapGesture(perform: flip)
            .gesture(spinGesture)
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
                .accessibilityIdentifier("detail.flip")
            }
        }
        .sensoryFeedback(.selection, trigger: flipTick)
        .onAppear { motion.start() }
        .onDisappear { motion.stop() }
    }

    private var spinGesture: some Gesture {
        DragGesture(minimumDistance: 6)
            .onChanged { value in
                guard !reduceMotion else { return }
                dragging = true
                dragAngle = Double(value.translation.width) * spinPerPoint
                dragPitch = max(-1, min(1, value.translation.height / 160))
            }
            .onEnded { value in
                guard !reduceMotion else { return }
                // Where it would coast to, snapped to a face; at most one flip per throw.
                let coast = angle + Double(value.predictedEndTranslation.width) * spinPerPoint
                let snapped = (coast / 180).rounded() * 180
                let target = min(angle + 180, max(angle - 180, snapped))
                if target != angle { flipTick += 1 }
                withAnimation(Theme.Motion.flip) {
                    angle = target
                    dragAngle = 0
                    dragPitch = 0
                    dragging = false
                }
            }
    }

    private func flip() {
        flipTick += 1
        withAnimation(reduceMotion ? .easeInOut(duration: 0.2) : Theme.Motion.flip) { angle += 180 }
    }

    // MARK: Front

    private var front: some View {
        VStack(spacing: Theme.Space.m) {
            artWindow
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
            HStack(alignment: .bottom) {
                credits
                Spacer()
                cardNumber
            }
        }
        .padding(Theme.Space.l)
        .modifier(CardFace(rarity: sticker.rarity, showsHolo: true))
    }

    /// Sticker in a printed, recessed window with a starburst behind it.
    private var artWindow: some View {
        let window = RoundedRectangle(cornerRadius: Theme.Radius.button, style: .continuous)
        return StickerView(sticker: sticker, size: width * 0.5, tilt: dragging ? tilt : nil)
            .frame(maxWidth: .infinity)
            .frame(height: width * 0.6)
            .background {
                window
                    .fill(RadialGradient(colors: [Theme.pinkMist, windowTint],
                                         center: .center, startRadius: 10, endRadius: width * 0.45))
                    .overlay { Sunburst(rays: 24).opacity(0.3).clipShape(window) }
            }
            .overlay {
                window.strokeBorder(
                    LinearGradient(colors: [Theme.pinkInk.opacity(0.35), Theme.stickerBorder],
                                   startPoint: .top, endPoint: .bottom),
                    lineWidth: 2)
            }
    }

    private var windowTint: Color {
        switch sticker.rarity {
        case .common: Theme.pink
        case .rare: Theme.rareBlue.opacity(0.6)
        case .holo: Theme.pink
        case .legendary: Theme.legendaryGold.opacity(0.7)
        }
    }

    // MARK: Back

    private var back: some View {
        VStack(alignment: .leading, spacing: Theme.Space.m) {
            header
            statsPanel
            storyPanel
            Spacer(minLength: 0)
            HStack(alignment: .bottom) {
                credits
                Spacer()
                StickerView(sticker: sticker, size: 52, showsEffects: false)
                    .rotationEffect(.degrees(-8))
            }
        }
        .padding(Theme.Space.l)
        .background(alignment: .bottomTrailing) { watermark }
        .modifier(CardFace(rarity: sticker.rarity, showsHolo: false))
    }

    private var header: some View {
        HStack(spacing: Theme.Space.s) {
            ZStack {
                Circle().fill(Theme.pink)
                Image(systemName: "heart.fill")
                    .font(.system(size: 13, weight: .black))
                    .foregroundStyle(Theme.stickerBorder)
            }
            .frame(width: 28, height: 28)
            .overlay(Circle().strokeBorder(Theme.stickerBorder, lineWidth: 2))
            VStack(alignment: .leading, spacing: 0) {
                Text("Stats").font(Theme.Fonts.title).foregroundStyle(Theme.pinkInk)
                cardNumber
            }
            Spacer(minLength: Theme.Space.s)
            RarityBadge(rarity: sticker.rarity)
                .fixedSize()
        }
    }

    private var statsPanel: some View {
        let panel = RoundedRectangle(cornerRadius: Theme.Radius.chip, style: .continuous)
        return Group {
            if sticker.stats.isEmpty {
                Text("No stats yet").font(Theme.Fonts.body).foregroundStyle(Theme.inkSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                StatBarsView(stats: sticker.stats, filled: flipped)
            }
        }
        .padding(Theme.Space.m)
        .background(panel.fill(Theme.pinkSoft))
        .overlay {
            // Printed inset: dark top edge, light bottom edge.
            panel.strokeBorder(
                LinearGradient(colors: [Theme.pinkInk.opacity(0.25), Theme.stickerBorder],
                               startPoint: .top, endPoint: .bottom),
                lineWidth: 1.5)
        }
    }

    private var storyPanel: some View {
        VStack(alignment: .leading, spacing: Theme.Space.xs) {
            Text(sticker.kind == .place ? "The place" : "The story")
                .captionStyle()
                .foregroundStyle(Theme.pinkDeep)
            HStack(alignment: .top, spacing: Theme.Space.xs) {
                Text("“")
                    .font(Theme.Fonts.display)
                    .foregroundStyle(Theme.pink)
                    .offset(y: -6)
                Text(sticker.story.isEmpty ? sticker.flavor : sticker.story)
                    .font(Theme.Fonts.flavor)
                    .foregroundStyle(Theme.ink)
                    .lineLimit(4)
                    .minimumScaleFactor(0.8)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    /// Big faint emblem printed in the corner of the back.
    private var watermark: some View {
        Image(systemName: "heart.fill")
            .font(.system(size: width * 0.55, weight: .black))
            .foregroundStyle(Theme.pink.opacity(0.18))
            .rotationEffect(.degrees(-14))
            .offset(x: width * 0.12, y: width * 0.08)
            .accessibilityHidden(true)
    }

    // MARK: Shared bits

    private var credits: some View {
        let creator = People.shared.creator(of: sticker)
        return HStack(spacing: Theme.Space.s) {
            PersonAvatarView(image: creator.image, size: 30)
            VStack(alignment: .leading, spacing: 2) {
                Label(sticker.kind.label, systemImage: sticker.kind.symbol)
                    .font(Theme.Fonts.caption)
                    .foregroundStyle(Theme.pinkDeep)
                Text("by \(creator.name) · \(sticker.createdAt.formatted(date: .abbreviated, time: .omitted))")
                    .font(Theme.Fonts.caption)
                    .foregroundStyle(Theme.inkSecondary)
            }
        }
    }

    /// Stable collector number from the sticker's id, e.g. "No. 042 · Series 1".
    private var cardNumber: some View {
        let n = sticker.id.uuid.0 % 200 + 1
        return Text("No. \(String(format: "%03d", Int(n))) · Series 1")
            .font(Theme.Fonts.caption)
            .monospacedDigit()
            .foregroundStyle(Theme.inkSecondary)
    }
}

/// Card stock face with rarity frame, inner printed line, and (front of shiny cards) holo foil.
private struct CardFace: ViewModifier {
    let rarity: Rarity
    let showsHolo: Bool
    @Environment(\.cardTilt) private var tilt

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous)
        content
            .modifier(CardSurface(fill: Theme.pinkMist))
            .overlay {
                if rarity.isShiny && showsHolo {
                    HoloShimmer(tilt: tilt == .zero ? nil : tilt, intensity: 0.18)
                        .blendMode(.overlay)
                        .clipShape(shape)
                        .allowsHitTesting(false)
                }
            }
            .overlay(shape.strokeBorder(Theme.rarityStyle(rarity), lineWidth: rarity == .common ? 6 : 8))
            .overlay(shape.inset(by: 9).strokeBorder(Theme.stickerBorder, lineWidth: 1.5))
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

import SwiftUI

/// Peel → rise → drop/land reveal for a freshly made sticker (DESIGN.md motion spec, ≤2.5s).
/// Presented full screen by the capture flow. Calls `onDone` when the user taps "Add to book".
struct RevealView: View {
    let sticker: Sticker
    var onDone: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    // Sticker motion
    @State private var appeared = false
    @State private var curl: Double = 60
    @State private var scale: CGFloat = 0.9
    @State private var lift: CGFloat = 0
    @State private var squash: CGFloat = 1
    @State private var glow = false
    // Info stagger: 1 name, 2 badge, 3 flavor, 4 stats, 5 button
    @State private var step = 0
    // Haptic / effect triggers
    @State private var peelTick = 0
    @State private var landTick = 0
    @State private var successTick = 0
    @State private var burstTick = 0

    private let stickerSize: CGFloat = 240

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()

            RadialGradient(colors: [sticker.rarity.color.opacity(0.55), .clear],
                           center: .center, startRadius: 10, endRadius: 260)
                .frame(width: 520, height: 520)
                .scaleEffect(glow ? 1 : 0.6)
                .opacity(glow ? 1 : 0)
                .offset(y: -150)
                .allowsHitTesting(false)

            VStack(spacing: Theme.Space.l) {
                Spacer(minLength: Theme.Space.xl)

                ZStack {
                    SparkleBurst(trigger: burstTick, radius: stickerSize * 0.85)
                    StickerView(sticker: sticker, size: stickerSize)
                        .scaleEffect(x: 1 + (1 - squash) * 0.6, y: squash, anchor: .bottom)
                        .rotation3DEffect(.degrees(curl), axis: (x: 1, y: -1, z: 0),
                                          anchor: .bottomLeading, perspective: 0.5)
                        .scaleEffect(scale)
                        .offset(y: lift)
                        .opacity(appeared ? 1 : 0)
                }
                .frame(height: stickerSize + Theme.Space.xxl)

                VStack(spacing: Theme.Space.m) {
                    Text(sticker.name)
                        .font(Theme.Fonts.display)
                        .foregroundStyle(Theme.pinkInk)
                        .multilineTextAlignment(.center)
                        .minimumScaleFactor(0.6)
                        .lineLimit(2)
                        .modifier(StaggerIn(visible: step >= 1))

                    HStack(spacing: Theme.Space.s) {
                        RarityBadge(rarity: sticker.rarity)
                        Label(sticker.kind.label, systemImage: sticker.kind.symbol)
                            .font(Theme.Fonts.caption)
                            .foregroundStyle(Theme.inkSecondary)
                    }
                    .modifier(StaggerIn(visible: step >= 2))

                    Text(sticker.flavor)
                        .font(Theme.Fonts.flavor)
                        .foregroundStyle(Theme.inkSecondary)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                        .modifier(StaggerIn(visible: step >= 3))

                    if !sticker.stats.isEmpty {
                        StatBarsView(stats: sticker.stats, filled: step >= 4)
                            .padding(Theme.Space.l)
                            .background(RoundedRectangle(cornerRadius: Theme.Radius.card).fill(Theme.pinkMist))
                            .shadow(color: Theme.shadow, radius: 8, y: 4)
                            .modifier(StaggerIn(visible: step >= 4))
                    }
                }
                .padding(.horizontal, Theme.Space.xl)

                Spacer(minLength: Theme.Space.l)

                Button(action: onDone) {
                    Label("Add to book", systemImage: "book.closed.fill")
                }
                .buttonStyle(PinkButtonStyle())
                .padding(.horizontal, Theme.Space.xl)
                .padding(.bottom, Theme.Space.l)
                .modifier(StaggerIn(visible: step >= 5))
                .disabled(step < 5)
            }
        }
        .sensoryFeedback(.impact(weight: .light), trigger: peelTick)
        .sensoryFeedback(.impact(weight: .heavy), trigger: landTick)
        .sensoryFeedback(.success, trigger: successTick)
        .task { await runSequence() }
    }

    @MainActor
    private func runSequence() async {
        let shiny = sticker.rarity.isShiny

        if reduceMotion {
            curl = 0; scale = 1
            withAnimation(.easeInOut(duration: 0.4)) { appeared = true; glow = true }
            landTick += 1
            if shiny { successTick += 1 }
            try? await Task.sleep(for: .milliseconds(300))
            withAnimation(.easeInOut(duration: 0.4)) { step = 5 }
            return
        }

        // 1. Peel: flat at 0.9 with a curled corner → 0°. (~0.45s)
        peelTick += 1
        withAnimation(.easeOut(duration: 0.15)) { appeared = true }
        withAnimation(Theme.Motion.peel) { curl = 0; scale = 1 }
        try? await Task.sleep(for: .milliseconds(450))

        // 2. Rise: y −40, scale 1.15. (~0.3s)
        withAnimation(Theme.MotionExtra.rise) { lift = -40; scale = 1.15 }
        try? await Task.sleep(for: .milliseconds(300))

        // 3. Drop to rest with a bouncy spring; squash on contact.
        withAnimation(Theme.Motion.drop) { lift = 0; scale = 1 }
        try? await Task.sleep(for: .milliseconds(150))
        landTick += 1
        if shiny { successTick += 1; burstTick += 1 }
        withAnimation(.easeOut(duration: 0.5)) { glow = true }
        withAnimation(Theme.MotionExtra.squash) { squash = 0.92 }
        try? await Task.sleep(for: .milliseconds(90))
        withAnimation(Theme.Motion.drop) { squash = 1 }
        try? await Task.sleep(for: .milliseconds(150))

        // 4. Info stagger. (~0.6s) — total ≈ 1.75s
        for s in 1...5 {
            withAnimation(Theme.MotionExtra.info) { step = s }
            try? await Task.sleep(for: .milliseconds(120))
        }
    }
}

/// Fade + slide-up entrance used by the reveal's info stagger.
private struct StaggerIn: ViewModifier {
    var visible: Bool
    func body(content: Content) -> some View {
        content
            .opacity(visible ? 1 : 0)
            .offset(y: visible ? 0 : 14)
    }
}

#if DEBUG
#Preview("Reveal – legendary") {
    RevealView(sticker: PreviewContainer.sticker(.legendary), onDone: {})
        .modelContainer(PreviewContainer.container)
}

#Preview("Reveal – common") {
    RevealView(sticker: PreviewContainer.sticker(.common), onDone: {})
        .modelContainer(PreviewContainer.container)
}
#endif

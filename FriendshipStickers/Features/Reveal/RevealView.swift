import SwiftUI

/// Peel → rise → drop/land reveal for a freshly made sticker (DESIGN.md motion spec, ≤2.5s).
/// Presented full screen by the capture flow. Rarity is rolled but kept secret here (neutral pink
/// treatment for every sticker); it's revealed when the pack is opened. "Seal in a pack" opens the
/// mandatory pack chooser; once a pack is picked the sticker drops into it sealed and `onDone` is called.
struct RevealView: View {
    let sticker: Sticker
    var onDone: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.modelContext) private var modelContext

    // Sticker motion
    @State private var appeared = false
    @State private var curl: Double = 60
    @State private var scale: CGFloat = 0.9
    @State private var lift: CGFloat = 0
    @State private var squash: CGFloat = 1
    @State private var glow = false
    // Info stagger: 1 name, 2 kind, 3 flavor, 4 (spare), 5 button
    @State private var step = 0
    // Haptic / effect triggers
    @State private var peelTick = 0
    @State private var landTick = 0
    @State private var successTick = 0
    @State private var burstTick = 0
    // Pack step
    @State private var showChooser = false
    @State private var chosenPack: Pack?
    @State private var dropping = false
    @State private var packBump = false
    @State private var packTick = 0

    private let stickerSize: CGFloat = 240

    var body: some View {
        ZStack {
            VStack(spacing: Theme.Space.l) {
                Spacer(minLength: Theme.Space.xl)

                ZStack {
                    SparkleBurst(trigger: burstTick, radius: stickerSize * 0.85)
                    StickerView(sticker: sticker, size: stickerSize, hidesRarity: true)
                        .scaleEffect(x: 1 + (1 - squash) * 0.6, y: squash, anchor: .bottom)
                        .rotation3DEffect(.degrees(curl), axis: (x: 1, y: -1, z: 0),
                                          anchor: .bottomLeading, perspective: 0.5)
                        .scaleEffect(scale)
                        .offset(y: lift)
                        .scaleEffect(dropping ? 0.2 : 1)
                        .offset(y: dropping ? 430 : 0)
                        .opacity(appeared ? (dropping ? 0 : 1) : 0)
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

                    Label(sticker.kind.label, systemImage: sticker.kind.symbol)
                        .font(Theme.Fonts.caption)
                        .foregroundStyle(Theme.inkSecondary)
                        .modifier(StaggerIn(visible: step >= 2))

                    Text(sticker.flavor)
                        .font(Theme.Fonts.flavor)
                        .foregroundStyle(Theme.inkSecondary)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                        .modifier(StaggerIn(visible: step >= 3))

                    if let info = sticker.placeInfo, !info.venueName.isEmpty {
                        Label("\(info.venueName) · lore by Context.dev", systemImage: "mappin.and.ellipse")
                            .font(Theme.Fonts.caption)
                            .foregroundStyle(Theme.pinkInk)
                            .lineLimit(1)
                            .padding(.horizontal, Theme.Space.m)
                            .padding(.vertical, Theme.Space.xs)
                            .background(Capsule().fill(Theme.pinkSoft))
                            .modifier(StaggerIn(visible: step >= 3))
                    }
                }
                .padding(.horizontal, Theme.Space.xl)
                .opacity(chosenPack == nil ? 1 : 0)

                Spacer(minLength: Theme.Space.l)

                if let chosenPack {
                    VStack(spacing: Theme.Space.xs) {
                        MiniPackView(pack: chosenPack, width: 96)
                            .scaleEffect(x: packBump ? 1.08 : 1, y: packBump ? 0.94 : 1, anchor: .bottom)
                        Text("Sealed in \(chosenPack.title)")
                            .font(Theme.Fonts.headline)
                            .foregroundStyle(Theme.pinkInk)
                            .multilineTextAlignment(.center)
                        Text("Open it in Packs to see its rarity!")
                            .font(Theme.Fonts.body)
                            .foregroundStyle(Theme.inkSecondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.bottom, Theme.Space.l)
                    .transition(.scale(scale: 0.6).combined(with: .opacity))
                } else {
                    Button { showChooser = true } label: {
                        Label("Seal in a pack", systemImage: "shippingbox.fill")
                    }
                    .buttonStyle(PinkButtonStyle())
                    .padding(.horizontal, Theme.Space.xl)
                    .padding(.bottom, Theme.Space.l)
                    .modifier(StaggerIn(visible: step >= 5))
                    .disabled(step < 5)
                }
            }
        }
        .sheet(isPresented: $showChooser) {
            PackChooserSheet(sticker: sticker, onChoose: choose)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background {
            ZStack {
                Theme.background
                // Glow lives in the background so its fixed size can't widen the layout.
                RadialGradient(colors: [Theme.pink.opacity(0.55), .clear],
                               center: .center, startRadius: 10, endRadius: 260)
                    .frame(width: 520, height: 520)
                    .scaleEffect(glow ? 1 : 0.6)
                    .opacity(glow ? 1 : 0)
                    .offset(y: -150)
            }
            .ignoresSafeArea()
            .allowsHitTesting(false)
        }
        .sensoryFeedback(.impact(weight: .light), trigger: peelTick)
        .sensoryFeedback(.impact(weight: .heavy), trigger: landTick)
        .sensoryFeedback(.success, trigger: successTick)
        .sensoryFeedback(.success, trigger: packTick)
        .task { await runSequence() }
    }

    /// Seals the sticker into `pack` (not in the Book until the pack is opened), then plays the drop beat.
    private func choose(_ pack: Pack) {
        sticker.pack = pack
        sticker.inBook = false
        try? modelContext.save()
        showChooser = false
        Task { await dropIntoPack(pack) }
    }

    @MainActor
    private func dropIntoPack(_ pack: Pack) async {
        try? await Task.sleep(for: .milliseconds(350)) // let the sheet slide away
        if reduceMotion {
            withAnimation(.easeInOut(duration: 0.3)) { chosenPack = pack; dropping = true }
            packTick += 1
            try? await Task.sleep(for: .milliseconds(1400))
            onDone()
            return
        }
        withAnimation(Theme.Motion.fan) { chosenPack = pack }
        try? await Task.sleep(for: .milliseconds(250))
        withAnimation(.easeIn(duration: 0.4)) { dropping = true }
        try? await Task.sleep(for: .milliseconds(380))
        packTick += 1
        withAnimation(Theme.MotionExtra.squash) { packBump = true }
        try? await Task.sleep(for: .milliseconds(110))
        withAnimation(Theme.Motion.drop) { packBump = false }
        try? await Task.sleep(for: .milliseconds(1400)) // time to read "Sealed in…"
        onDone()
    }

    @MainActor
    private func runSequence() async {
        if reduceMotion {
            curl = 0; scale = 1
            withAnimation(.easeInOut(duration: 0.4)) { appeared = true; glow = true }
            landTick += 1
            successTick += 1 // same for every sticker: rarity stays secret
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
        landTick += 1; SoundFX.play(.thunk)
        successTick += 1; burstTick += 1 // neutral for everyone; rarity stays secret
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

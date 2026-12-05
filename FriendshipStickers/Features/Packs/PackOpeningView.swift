import SwiftUI
import SwiftData

/// Full-screen pack opening: shake 3x → rip it open by hand from the notch (the strip peels
/// away progressively with uneven rip haptics, then is yanked off) → cards rise and fan out → flip one by one, rarest LAST after a pause with a flash,
/// sparkles and a success haptic → "Add to book".
struct PackOpeningView: View {
    let pack: Pack

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private enum Phase { case intro, ready, dealing, done }

    /// Rarest last.
    @State private var cards: [Sticker]
    @State private var phase: Phase = .intro
    @State private var shake: Double = 0
    @State private var tearProgress: CGFloat = 0
    /// Progress at which the last rip haptic fired.
    @State private var ripTickAt: CGFloat = 0
    @State private var torn = false
    @State private var bodyGone = false
    @State private var risen: Set<Int> = []
    @State private var fanned: Set<Int> = []
    @State private var flipped: Set<Int> = []
    @State private var flash: Double = 0
    @State private var showSparkles = false
    @State private var sparkleBurst = false
    @State private var hintPulse = false
    @State private var confettiTick = 0

    init(pack: Pack) {
        self.pack = pack
        // Only the sealed stickers (the user's own packs keep already-opened ones inside too).
        // Every opening gives at most Pack.size stickers (random pick, revealed rarest last); any
        // extra sealed stickers in the user's own packs stay sealed for the next opening.
        let sealed = pack.revealOrder.filter { !$0.inBook }
        let pool = sealed.isEmpty ? pack.revealOrder : sealed
        let pick = pool.count > Pack.size ? Array(pool.shuffled().prefix(Pack.size)) : pool
        _cards = State(initialValue: pick.sorted { $0.rarity < $1.rarity })
    }

    private let W = PackWrapperView.width
    private let H = PackWrapperView.height
    private var tearY: CGFloat { PackWrapperView.tearY }
    private var rarest: Sticker? { cards.last }
    private var rarestIndex: Int { cards.count - 1 }

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()

            VStack(spacing: Theme.Space.l) {
                header
                    .padding(.top, Theme.Space.xxl + Theme.Space.xl) // clears the X button
                Spacer(minLength: 0)
                stage
                    .zIndex(1) // confetti falls over the footer
                Spacer(minLength: 0)
                footer
                    .padding(.horizontal, Theme.Space.l)
                    .padding(.bottom, Theme.Space.l)
                    .frame(height: 90)
            }

            // White flash for the rare reveal
            Theme.stickerBorder
                .opacity(flash)
                .ignoresSafeArea()
                .allowsHitTesting(false)
        }
        .overlay(alignment: .topLeading) { closeButton }
        .task {
            SoundFX.preload()
            await intro()
        }
    }

    // MARK: Header / footer

    private var header: some View {
        VStack(spacing: Theme.Space.xs) {
            Group {
                if phase == .done, let rarest {
                    Text("\(rarest.rarity.label) pull!")
                } else {
                    Text(pack.isMine ? "Open \(pack.title)" : "\(pack.fromFriend) sent you a pack!")
                }
            }
            .font(Theme.Fonts.display)
            .foregroundStyle(Theme.pinkInk)
            .multilineTextAlignment(.center)
            .lineLimit(2).minimumScaleFactor(0.6)
            .contentTransition(.opacity)

            Text(phase == .done ? "\(cards.count) new sticker\(cards.count == 1 ? "" : "s") for your book"
                                : "Pull from the notch to rip it open")
                .font(Theme.Fonts.body)
                .foregroundStyle(Theme.inkSecondary)
                .opacity(phase == .dealing ? 0 : 1)
        }
        .padding(.horizontal, Theme.Space.xl)
        .animation(.easeInOut(duration: 0.25), value: phase)
    }

    @ViewBuilder
    private var footer: some View {
        if phase == .done {
            Button(action: addToBook) {
                Label("Add to book", systemImage: "book.closed.fill")
            }
            .buttonStyle(PinkButtonStyle())
            .transition(.move(edge: .bottom).combined(with: .opacity))
        } else if phase == .ready {
            HStack(spacing: Theme.Space.s) {
                Image(systemName: "hand.point.up.left.fill")
                    .offset(x: hintPulse && !reduceMotion ? 14 : -14)
                Text("Rip it open")
            }
            .font(Theme.Fonts.headline)
            .foregroundStyle(Theme.pinkDeep)
            .transition(.opacity)
            .onAppear {
                withAnimation(.easeInOut(duration: 0.8).repeatForever(autoreverses: true)) { hintPulse = true }
            }
        } else {
            Color.clear
        }
    }

    private var closeButton: some View {
        Button {
            dismiss()
        } label: {
            Image(systemName: "xmark")
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(Theme.pinkInk)
                .frame(width: 36, height: 36)
                .background(Circle().fill(Theme.pinkMist))
                .shadow(color: Theme.shadow, radius: 4, y: 2)
        }
        .padding(.leading, Theme.Space.l)
        .padding(.top, Theme.Space.s)
        .opacity(phase == .dealing ? 0 : 1)
        .accessibilityLabel("Close")
    }

    // MARK: Stage

    private var stage: some View {
        ZStack {
            // Glow behind the rarest once it's revealed
            if let rarest, flipped.contains(rarestIndex) {
                Circle()
                    .fill(rarest.rarity.color)
                    .frame(width: 220, height: 220)
                    .blur(radius: 50)
                    .opacity(0.7)
                    .offset(cardOffset(rarestIndex))
                    .transition(.opacity)
            }

            ForEach(Array(cards.enumerated()), id: \.element.id) { i, sticker in
                card(i, sticker)
            }

            if showSparkles && !reduceMotion {
                PackSparkleBurst(burst: sparkleBurst, tint: rarest?.rarity.color ?? Theme.pinkDeep)
                    .offset(cardOffset(rarestIndex))
                    .allowsHitTesting(false)
                    .zIndex(30)
            }

            pack3D.zIndex(10)
            tearHitArea.zIndex(12)
        }
        .overlay {
            // Oversized so pieces can fly above the header and fall past the footer.
            ConfettiBurst(trigger: confettiTick, size: rarest?.rarity == .legendary ? .big : .small)
                .frame(width: 900, height: 1500)
                .offset(cardOffset(rarestIndex))
        }
        .frame(maxWidth: .infinity)
        .frame(height: 440)
    }

    /// Real-3D pack: shake, tear (top strip tumbles off its hinge) and drop all happen in
    /// SceneKit. Big canvas so the flying strip isn't clipped by the stage.
    private var pack3D: some View {
        Pack3DView(config: .init(fromFriend: pack.fromFriend, count: cards.count, cover: pack.coverImage,
                                 showsTearLine: true, tearProgress: tearProgress,
                                 shake: shake, torn: torn, bodyGone: bodyGone, bobs: false),
                   canvasPadding: 260)
            .onTapGesture { tear() }
            .allowsHitTesting(phase == .ready)
    }

    /// Rip by hand: drag from the notch across the top. Each bit of progress fires an uneven
    /// rigid tick, like film fibers giving way. Tap still opens it in one go.
    private var tearHitArea: some View {
        Color.clear
            .contentShape(Rectangle())
            .frame(width: W + 40, height: tearY + 40)
            .offset(y: -H / 2 + (tearY + 40) / 2 - 10)
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { v in
                        guard phase == .ready else { return }
                        if v.translation == .zero { PackHaptics.prepareRip() }
                        let p = min(1, abs(v.translation.width) / (W * 0.7))
                        guard p > tearProgress else { return }
                        // Stick-slip: a tick every few percent, each a slightly different strength.
                        while ripTickAt + 0.045 <= p {
                            ripTickAt += 0.045
                            PackHaptics.ripTick(0.35 + 0.65 * CGFloat.random(in: 0...1) * (0.5 + ripTickAt / 2))
                            SoundFX.play(.crinkle, pitch: .random(in: 0.85...1.2), volume: 0.6 + Float(ripTickAt) * 0.4)
                        }
                        tearProgress = p
                        if tearProgress >= 1 { tear() }
                    }
                    .onEnded { v in
                        guard phase == .ready else { return }
                        let isTap = abs(v.translation.width) < 8 && abs(v.translation.height) < 8
                        if isTap || tearProgress > 0.5 {
                            tear()
                        } else {
                            // Let go early: the strip settles back down.
                            if tearProgress > 0 {
                                PackHaptics.impact(.soft)
                                SoundFX.play(.crinkle, pitch: 0.75, volume: 0.5)
                            }
                            ripTickAt = 0
                            withAnimation(Theme.Motion.press) { tearProgress = 0 }
                        }
                    }
            )
            .allowsHitTesting(phase == .ready)
    }

    private func card(_ i: Int, _ sticker: Sticker) -> some View {
        let isFanned = fanned.contains(i)
        let isRisen = risen.contains(i)
        let isRarest = i == rarestIndex
        let offset: CGSize
        let angle: Double
        let scale: CGFloat
        if isFanned || reduceMotion {
            offset = cardOffset(i); angle = cardAngle(i); scale = isRarest ? 1.1 : 1
        } else if isRisen {
            let s = CGFloat(slot(i)) - CGFloat(cards.count - 1) / 2
            offset = CGSize(width: s * 18, height: -190); angle = 0; scale = 0.9
        } else {
            offset = CGSize(width: 0, height: 20); angle = 0; scale = 0.85
        }
        // The card casts its own lift-aware shadow; the rarest does a 1½-turn reveal.
        return PackCardView(sticker: sticker, faceUp: flipped.contains(i), spins: isRarest ? 1 : 0)
            .scaleEffect(scale)
            .rotationEffect(.degrees(angle))
            .offset(offset)
            .opacity(reduceMotion ? (isFanned ? 1 : 0) : 1)
            .zIndex(isFanned ? (isRarest ? 20 : 15) : Double(i))
            .onTapGesture {
                guard phase == .done else { return }
                PackHaptics.selection()
                SoundFX.play(.pop, pitch: 1.1)
                withAnimation(flipAnimation) {
                    if flipped.contains(i) { flipped.remove(i) } else { flipped.insert(i) }
                }
            }
    }

    // MARK: Layout helpers

    /// Fan slot for card i (left → right). The rarest takes the center slot.
    private func slot(_ i: Int) -> Int {
        let n = cards.count
        guard n > 1 else { return 0 }
        let center = (n - 1) / 2
        if i == n - 1 { return center }
        let others = (0..<n).filter { $0 != center }
        return others[min(i, others.count - 1)]
    }

    private func cardOffset(_ i: Int) -> CGSize {
        guard i >= 0, !cards.isEmpty else { return .zero }
        let n = cards.count
        let spacing = min(112, 340 / CGFloat(max(n, 1)))
        let s = CGFloat(slot(i)) - CGFloat(n - 1) / 2
        return CGSize(width: s * spacing, height: abs(s) * 16)
    }

    private func cardAngle(_ i: Int) -> Double {
        let n = cards.count
        guard n > 1 else { return 0 }
        return -12 + 24 * Double(slot(i)) / Double(n - 1)
    }

    private var flipAnimation: Animation {
        reduceMotion ? .easeInOut(duration: 0.25) : Theme.Motion.flip
    }

    // MARK: Sequence

    private func sleep(_ s: Double) async {
        try? await Task.sleep(for: .seconds(s))
    }

    private func intro() async {
        await sleep(0.35)
        for _ in 0..<3 {
            PackHaptics.impact(.light)
            if !reduceMotion {
                withAnimation(.easeInOut(duration: 0.06)) { shake = 6 }
                await sleep(0.06)
                withAnimation(.easeInOut(duration: 0.06)) { shake = -6 }
                await sleep(0.06)
                withAnimation(.easeInOut(duration: 0.06)) { shake = 0 }
            }
            await sleep(0.18)
        }
        withAnimation(.easeInOut(duration: 0.25)) { phase = .ready }
    }

    private func tear() {
        guard phase == .ready else { return }
        phase = .dealing
        PackHaptics.impact(.heavy) // the final yank
        SoundFX.play(.rip)
        withAnimation(reduceMotion ? .easeOut(duration: 0.25) : Theme.Motion.tear) {
            tearProgress = 1
            torn = true
        }
        Task { await deal() }
    }

    private func deal() async {
        await sleep(0.2)
        let n = cards.count
        let move: Animation = reduceMotion ? .easeOut(duration: 0.3) : Theme.Motion.fan

        if !reduceMotion {
            for i in 0..<n {
                withAnimation(move) { _ = risen.insert(i) }
                await sleep(0.12)
            }
            await sleep(0.15)
        }
        withAnimation(.easeIn(duration: 0.35)) { bodyGone = true }
        SoundFX.play(.whoosh)
        for i in 0..<n {
            withAnimation(move) { _ = fanned.insert(i) }
            PackHaptics.impact(.soft)
            await sleep(0.12)
        }
        await sleep(0.25)

        // Flip everything but the rarest.
        for i in 0..<max(0, n - 1) {
            PackHaptics.selection()
            SoundFX.play(.pop, pitch: 0.9 + 0.08 * Float(i))
            withAnimation(flipAnimation) { _ = flipped.insert(i) }
            await sleep(0.25)
        }

        // Beat... then the rare one.
        if n > 0 {
            showSparkles = true // inserted collapsed; burst animates next
            await sleep(0.4)
            PackHaptics.success()
            switch rarest?.rarity ?? .common {
            case .legendary: SoundFX.play(.fanfare)
            case .rare, .holo: SoundFX.play(.chime)
            case .common: SoundFX.play(.pop, pitch: 1.2)
            }
            // Confetti for shiny pulls (big for Legendary, small for Holo); skipped under Reduce Motion.
            if rarest?.rarity.isShiny == true, !reduceMotion { confettiTick += 1 }
            withAnimation(.easeOut(duration: 0.08)) { flash = reduceMotion ? 0.5 : 0.9 }
            withAnimation(flipAnimation) { _ = flipped.insert(rarestIndex) }
            if !reduceMotion {
                withAnimation(.easeOut(duration: 0.9)) { sparkleBurst = true }
            }
            await sleep(0.1)
            withAnimation(.easeOut(duration: 0.45)) { flash = 0 }
            await sleep(0.5)
        }
        withAnimation(Theme.Motion.fan) { phase = .done }
    }

    private func addToBook() {
        for s in cards { s.inBook = true }
        // The user's own packs stay around and become openable again when new stickers are sealed in.
        if !pack.isMine { pack.opened = true }
        try? modelContext.save()
        PackHaptics.impact(.medium)
        dismiss()
    }
}

/// Radial sparkle burst for the rare reveal.
private struct PackSparkleBurst: View {
    var burst: Bool
    var tint: Color

    var body: some View {
        ZStack {
            ForEach(0..<14, id: \.self) { i in
                let angle = Double(i) / 14 * 2 * .pi
                let reach: CGFloat = 120 + CGFloat(i % 3) * 30
                Image(systemName: i.isMultiple(of: 2) ? "sparkle" : "star.fill")
                    .font(.system(size: i.isMultiple(of: 3) ? 24 : 15, weight: .bold))
                    .foregroundStyle(i.isMultiple(of: 2) ? tint : Theme.pinkDeep)
                    .keyframeAnimator(initialValue: 0.0, trigger: burst) { content, t in
                        let dist = 20 + (reach - 20) * t
                        content
                            .scaleEffect(0.4 + 0.8 * t)
                            .offset(x: cos(angle) * dist, y: sin(angle) * dist)
                            .opacity(t < 0.001 ? 0 : 1 - t)
                    } keyframes: { _ in
                        CubicKeyframe(1.0, duration: 0.9)
                    }
            }
        }
    }
}

#Preview {
    let container = try! ModelContainer(for: Sticker.self, Pack.self, Friend.self,
                                        configurations: ModelConfiguration(isStoredInMemoryOnly: true))
    SeedData.seedIfNeeded(container.mainContext)
    let pack = try! container.mainContext.fetch(FetchDescriptor<Pack>()).first!
    return PackOpeningView(pack: pack)
        .modelContainer(container)
        .fontDesign(.rounded)
        .preferredColorScheme(.light)
}

import SwiftData
import SwiftUI

/// Their sticker ⇄ one of yours. Pick what to offer, confirm, watch them swap places.
struct TradeView: View {
    let original: Sticker
    let partner: FriendInventory.Holder
    var onBack: () -> Void
    var onDone: () -> Void

    private enum Phase { case picking, swapping, done }

    @Environment(\.modelContext) private var modelContext
    @Query(filter: #Predicate<Sticker> { $0.inBook }) private var mine: [Sticker]
    @State private var selectedKey: UUID?
    @State private var phase: Phase = .picking
    @State private var swapped = false
    @State private var given: Sticker?
    @State private var impact = 0
    @State private var success = 0
    @State private var traded = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private let inventory = FriendInventory.shared

    private let slot: CGFloat = 130
    private let gap: CGFloat = 44

    var body: some View {
        let offers = phase != .done
            ? TradeOffer.offers(from: mine, for: original, partner: partner.id, inventory: inventory) : []
        let chosen = offers.first { $0.id == selectedKey }
        GeometryReader { geo in
            let big = min((geo.size.width - Theme.Space.l * 2) * 0.62, 280)
            ScrollView {
                VStack(spacing: Theme.Space.l) {
                    header
                    Spacer(minLength: Theme.Space.s)
                    stage(chosen: chosen, big: big)
                        .id(reduceMotion && phase == .done)
                        .transition(.opacity)
                    if phase == .done {
                        result.transition(.opacity.combined(with: .offset(y: 16)))
                    }
                    Spacer(minLength: Theme.Space.s)
                    if phase == .done {
                        Button("Done", action: onDone)
                            .buttonStyle(PinkButtonStyle())
                            .disabled(!traded)
                            .transition(.opacity)
                    } else {
                        picker(offers, chosen: chosen)
                            .opacity(phase == .picking ? 1 : 0)
                            .allowsHitTesting(phase == .picking)
                    }
                }
                .padding(Theme.Space.l)
                .frame(minHeight: geo.size.height)
            }
            .scrollDisabled(phase != .picking)
        }
        .sensoryFeedback(.impact(weight: .medium), trigger: impact)
        .sensoryFeedback(.success, trigger: success)
        .onAppear {
            if selectedKey == nil { selectedKey = offers.first?.id }
        }
    }

    @ViewBuilder
    private var header: some View {
        if phase == .done {
            Text("Traded with \(partner.name)!")
                .font(Theme.Fonts.title)
                .foregroundStyle(Theme.pinkInk)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .frame(maxWidth: .infinity)
                .padding(.top, Theme.Space.m)
                .transition(.opacity)
        } else {
            HStack(spacing: Theme.Space.m) {
                if phase == .picking {
                    Button(action: onBack) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 15, weight: .bold, design: .rounded))
                            .foregroundStyle(Theme.pinkInk)
                            .frame(width: 36, height: 36)
                            .background(Circle().fill(Theme.pink))
                    }
                    .accessibilityLabel("Back")
                }
                PersonAvatarView(image: partner.image, size: 36, isSticker: false)
                Text("Trade with \(partner.name)")
                    .font(Theme.Fonts.title)
                    .foregroundStyle(Theme.pinkInk)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Spacer(minLength: 0)
            }
            .padding(.top, Theme.Space.m)
        }
    }

    // MARK: Stage

    /// One stage for the whole flow: two stickers cross, then yours shrinks away toward
    /// the friend's side while theirs glides to the center and grows into the payoff.
    private func stage(chosen: TradeOffer?, big: CGFloat) -> some View {
        let half = (slot + gap) / 2
        let done = phase == .done
        let small = (slot - 20) / big
        return ZStack {
            Circle()
                .fill(original.rarity.color)
                .frame(width: big * 0.95, height: big * 0.95)
                .blur(radius: 36)
                .opacity(done ? 0.6 : 0)
                .scaleEffect(done ? 1 : 0.5)
            SparkleBurst(trigger: success, radius: big * 0.85)
            Group {
                if done {
                    Color.clear
                } else if let shown = given ?? chosen?.sticker {
                    StickerView(sticker: shown, size: slot - 20, animatesEffects: false)
                } else {
                    placeholder
                }
            }
            .frame(width: slot, height: slot)
            .rotationEffect(.degrees(swapped ? 8 : 0))
            .scaleEffect(done ? 0.15 : 1)
            .opacity(done ? 0 : 1)
            .offset(x: done ? half + 50 : (swapped ? half : -half), y: done ? -big * 0.7 : 0)
            .zIndex(swapped ? 0 : 2)
            StickerView(sticker: original, size: big, animatesEffects: done)
                .scaleEffect(done ? 1 : small)
                .rotationEffect(.degrees(swapped && !done ? -8 : 0))
                .offset(x: done ? 0 : (swapped ? -half : half))
                .zIndex(1)
            if phase == .picking {
                Image(systemName: "arrow.left.arrow.right")
                    .font(.system(size: 18, weight: .heavy, design: .rounded))
                    .foregroundStyle(Theme.pinkInk)
                    .frame(width: 36, height: 36)
                    .background(Circle().fill(Theme.pink))
                    .zIndex(3)
            }
            if !done {
                Text("You give")
                    .font(Theme.Fonts.caption)
                    .foregroundStyle(Theme.inkSecondary)
                    .offset(x: -half, y: slot / 2 + Theme.Space.m)
                    .opacity(phase == .picking ? 1 : 0)
                Text("You get")
                    .font(Theme.Fonts.caption)
                    .foregroundStyle(Theme.pinkInk)
                    .offset(x: half, y: slot / 2 + Theme.Space.m)
                    .opacity(phase == .picking ? 1 : 0)
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: done ? big : slot + Theme.Space.xl * 2)
        .padding(.vertical, Theme.Space.m)
    }

    private var placeholder: some View {
        RoundedRectangle(cornerRadius: Theme.Radius.button, style: .continuous)
            .fill(Theme.pinkMist.opacity(0.7))
            .overlay {
                RoundedRectangle(cornerRadius: Theme.Radius.button, style: .continuous)
                    .strokeBorder(Theme.pinkDeep.opacity(0.35), style: StrokeStyle(lineWidth: 1.5, dash: [5, 4]))
            }
            .overlay(Text("Pick one").font(Theme.Fonts.caption).foregroundStyle(Theme.inkSecondary))
    }

    // MARK: Picker

    @ViewBuilder
    private func picker(_ offers: [TradeOffer], chosen: TradeOffer?) -> some View {
        if offers.isEmpty {
            Label("Nothing \(partner.name) needs yet. Open more packs!", systemImage: "sparkles")
                .font(Theme.Fonts.headline)
                .foregroundStyle(Theme.inkSecondary)
                .multilineTextAlignment(.center)
                .padding(Theme.Space.l)
        } else {
            VStack(alignment: .leading, spacing: Theme.Space.s) {
                Text(offers.first?.isSpare == true ? "Your spares" : "No spares, offer one of yours")
                    .font(Theme.Fonts.headline)
                    .foregroundStyle(Theme.pinkInk)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: Theme.Space.m) {
                        ForEach(offers) { offer in offerChip(offer, isOn: offer.id == chosen?.id) }
                    }
                    .padding(.vertical, Theme.Space.xs)
                }
            }
            Button { confirm(chosen) } label: {
                Label("Trade", systemImage: "arrow.left.arrow.right")
            }
            .buttonStyle(PinkButtonStyle())
            .disabled(chosen == nil)
            .opacity(chosen == nil ? 0.5 : 1)
            .padding(.top, Theme.Space.s)
        }
    }

    private func offerChip(_ offer: TradeOffer, isOn: Bool) -> some View {
        Button {
            withAnimation(Theme.Motion.press) { selectedKey = offer.id }
        } label: {
            VStack(spacing: Theme.Space.xs) {
                StickerView(sticker: offer.sticker, size: 64, showsEffects: false)
                    .frame(width: 76, height: 76)
                Text(offer.sticker.name)
                    .font(Theme.Fonts.caption)
                    .foregroundStyle(Theme.ink)
                    .lineLimit(1)
                    .frame(width: 84)
                Text(offer.isSpare ? "spare ×\(offer.copies - 1)" : "your last one")
                    .font(Theme.Fonts.caption)
                    .foregroundStyle(offer.isSpare ? Theme.pinkInk : Theme.inkSecondary)
                if !offer.friendHas {
                    Text("\(partner.name) needs it")
                        .font(Theme.Fonts.caption)
                        .foregroundStyle(Theme.pinkInk)
                        .lineLimit(1)
                        .frame(width: 84)
                }
            }
            .padding(Theme.Space.s)
            .background(
                RoundedRectangle(cornerRadius: Theme.Radius.chip, style: .continuous)
                    .fill(isOn ? Theme.pink : Theme.pinkMist)
            )
            .overlay(
                RoundedRectangle(cornerRadius: Theme.Radius.chip, style: .continuous)
                    .strokeBorder(isOn ? Theme.pinkDeep : Theme.pink, lineWidth: isOn ? 2 : 1)
            )
        }
        .buttonStyle(BookPressStyle())
    }

    // MARK: Result

    private var result: some View {
        VStack(spacing: Theme.Space.s) {
            Text(original.name)
                .font(Theme.Fonts.title)
                .foregroundStyle(Theme.ink)
                .multilineTextAlignment(.center)
            RarityBadge(rarity: original.rarity)
            HStack(spacing: Theme.Space.s) {
                PersonAvatarView(image: partner.image, size: 22, isSticker: false)
                Text("From \(partner.name) · now in your book")
                    .font(Theme.Fonts.caption)
                    .foregroundStyle(Theme.inkSecondary)
            }
            .padding(.top, Theme.Space.xs)
        }
    }

    // MARK: Trade

    private func confirm(_ offer: TradeOffer?) {
        guard let offer, phase == .picking else { return }
        let mine = offer.sticker
        given = mine
        impact += 1
        SoundFX.play(.whoosh)
        phase = .swapping
        if !reduceMotion {
            withAnimation(.spring(response: 0.55, dampingFraction: 0.72)) { swapped = true }
        }
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(reduceMotion ? 100 : 600))
            // End beat: yours flies off toward the friend, theirs lands big in the center.
            withAnimation(reduceMotion ? .easeInOut(duration: 0.3) : Theme.Motion.drop) {
                phase = .done
            }
            success += 1
            SoundFX.play(.chime)
            // Let the fly-off finish before deleting your copy, so nothing renders a deleted model.
            try? await Task.sleep(for: .milliseconds(450))
            given = nil
            TradeExecutor.trade(give: mine, for: original, with: partner.id, in: modelContext)
            traded = true
        }
    }
}

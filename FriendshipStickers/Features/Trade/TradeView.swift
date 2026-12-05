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
    private let inventory = FriendInventory.shared

    private let slot: CGFloat = 130
    private let gap: CGFloat = 44

    var body: some View {
        let offers = phase == .picking
            ? TradeOffer.offers(from: mine, for: original, partner: partner.id, inventory: inventory) : []
        let chosen = offers.first { $0.id == selectedKey }
        ScrollView {
            VStack(spacing: Theme.Space.l) {
                header
                stage(chosen: chosen)
                switch phase {
                case .picking: picker(offers, chosen: chosen)
                case .swapping: Color.clear.frame(height: 120)
                case .done: result
                }
            }
            .padding(Theme.Space.l)
        }
        .scrollDisabled(phase == .swapping)
        .sensoryFeedback(.impact(weight: .medium), trigger: impact)
        .sensoryFeedback(.success, trigger: success)
        .onAppear {
            if selectedKey == nil { selectedKey = offers.first?.id }
        }
    }

    private var header: some View {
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
            Text(phase == .done ? "Traded with \(partner.name)!" : "Trade with \(partner.name)")
                .font(Theme.Fonts.title)
                .foregroundStyle(Theme.pinkInk)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Spacer(minLength: 0)
        }
        .padding(.top, Theme.Space.m)
    }

    // MARK: Stage

    private func stage(chosen: TradeOffer?) -> some View {
        let travel = slot + gap
        return HStack(alignment: .top, spacing: gap) {
            VStack(spacing: Theme.Space.s) {
                Group {
                    if phase == .done {
                        Color.clear
                    } else if let shown = given ?? chosen?.sticker {
                        StickerView(sticker: shown, size: slot - 20, animatesEffects: false)
                    } else {
                        placeholder
                    }
                }
                .frame(width: slot, height: slot)
                .offset(x: swapped ? travel : 0)
                .rotationEffect(.degrees(swapped ? 8 : 0))
                .zIndex(1)
                Text(phase == .done ? " " : "You give")
                    .font(Theme.Fonts.caption)
                    .foregroundStyle(Theme.inkSecondary)
            }
            .zIndex(1)
            VStack(spacing: Theme.Space.s) {
                StickerView(sticker: original, size: slot - 20, animatesEffects: phase == .done)
                    .frame(width: slot, height: slot)
                    .offset(x: swapped && phase != .done ? -travel : 0)
                    .rotationEffect(.degrees(swapped && phase != .done ? -8 : 0))
                    .scaleEffect(phase == .done ? 1.25 : 1)
                Text(phase == .done ? "In your book" : "You get")
                    .font(Theme.Fonts.caption)
                    .foregroundStyle(Theme.pinkInk)
            }
        }
        .overlay {
            if phase == .picking {
                Image(systemName: "arrow.left.arrow.right")
                    .font(.system(size: 18, weight: .heavy, design: .rounded))
                    .foregroundStyle(Theme.pinkInk)
                    .frame(width: 36, height: 36)
                    .background(Circle().fill(Theme.pink))
                    .offset(y: -12)
            }
        }
        .frame(maxWidth: .infinity)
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
        VStack(spacing: Theme.Space.m) {
            Text("\(original.name) is in your book")
                .font(Theme.Fonts.headline)
                .foregroundStyle(Theme.ink)
                .multilineTextAlignment(.center)
            Button("Done", action: onDone)
                .buttonStyle(PinkButtonStyle())
        }
        .transition(.scale.combined(with: .opacity))
    }

    // MARK: Trade

    private func confirm(_ offer: TradeOffer?) {
        guard let offer, phase == .picking else { return }
        let mine = offer.sticker
        given = mine
        impact += 1
        SoundFX.play(.whoosh)
        phase = .swapping
        withAnimation(.spring(response: 0.6, dampingFraction: 0.72)) { swapped = true }
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(650))
            // Hide your old copy before deleting it, so nothing renders a deleted model.
            withAnimation(Theme.Motion.drop) {
                phase = .done
                swapped = false
            }
            TradeExecutor.trade(give: mine, for: original, with: partner.id, in: modelContext)
            success += 1
            SoundFX.play(.chime)
        }
    }
}

import SwiftData
import SwiftUI

/// "Get a new pack" chooser: you (your own creations) + each friend, with how many stickers
/// they have and how much of their collection you own. Picking one deals a sealed pack.
struct GetPackSheet: View {
    var onDealt: (Pack) -> Void = { _ in }

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Friend.createdAt) private var people: [Friend]
    @Query private var stickers: [Sticker]
    @State private var message: String?
    @State private var dealtTick = 0
    private let credits = PackCredits.shared

    /// You first, then friends in roster order.
    private var ordered: [Friend] { people.filter(\.isMe) + people.filter { !$0.isMe } }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: Theme.Space.m) {
                    CreditsPill()
                    Text(credits.canRedeem ? "Each new pack costs 1 credit" : "Out of credits for now")
                        .font(Theme.Fonts.caption)
                        .foregroundStyle(Theme.inkSecondary)
                    if let message {
                        Text(message)
                            .font(Theme.Fonts.body)
                            .foregroundStyle(Theme.pinkInk)
                            .multilineTextAlignment(.center)
                            .padding(Theme.Space.m)
                            .frame(maxWidth: .infinity)
                            .background(RoundedRectangle(cornerRadius: Theme.Radius.card).fill(Theme.pinkSoft))
                            .transition(.scale(scale: 0.9).combined(with: .opacity))
                    }
                    ForEach(ordered) { person in
                        Button { deal(from: person) } label: { row(person) }
                            .buttonStyle(RowPressStyle())
                    }
                }
                .padding(Theme.Space.l)
            }
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle("Get a new pack")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } }
            }
            .sensoryFeedback(.impact(weight: .medium), trigger: dealtTick)
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .presentationCornerRadius(Theme.Radius.pack)
    }

    private func row(_ person: Friend) -> some View {
        let count = PackDealer.collection(of: person, in: stickers).count
        let progress = CollectionProgress(of: person, all: stickers)
        return HStack(spacing: Theme.Space.m) {
            PersonAvatarView(image: person.avatarImage, size: 52)
            VStack(alignment: .leading, spacing: Theme.Space.xs) {
                Text(person.isMe ? "Mine" : person.name)
                    .font(Theme.Fonts.headline)
                    .foregroundStyle(Theme.pinkInk)
                Text(subtitle(person, count: count, progress: progress))
                    .font(Theme.Fonts.caption)
                    .foregroundStyle(Theme.inkSecondary)
                if count > 0 {
                    CollectionProgressBar(fraction: progress.fraction, height: 6)
                }
            }
            Spacer(minLength: Theme.Space.s)
            Image(systemName: count > 0 ? "gift.fill" : "camera.fill")
                .font(.system(size: 18, weight: .bold, design: .rounded))
                .foregroundStyle(count > 0 ? Theme.pinkDeep : Theme.inkSecondary)
        }
        .padding(Theme.Space.m)
        .background(RoundedRectangle(cornerRadius: Theme.Radius.card).fill(Theme.pinkMist))
        .overlay(RoundedRectangle(cornerRadius: Theme.Radius.card).strokeBorder(Theme.pink, lineWidth: 1.5))
        .opacity(count > 0 && credits.canRedeem ? 1 : 0.7)
    }

    private func subtitle(_ person: Friend, count: Int, progress: CollectionProgress) -> String {
        if count == 0 { return "Make a sticker first to deal your own pack" }
        let made = "\(count) sticker\(count == 1 ? "" : "s")"
        return "\(made) · \(progress.collected)/\(progress.total) collected"
    }

    private func deal(from person: Friend) {
        // The chooser enforces credits, so every entry point (Packs tab, Book) is covered.
        guard credits.canRedeem else {
            let wait = credits.nextCreditDate.map { PackCredits.countdown(to: $0, from: .now) } ?? "a bit"
            PackHaptics.impact(.rigid)
            withAnimation(Theme.Motion.press) { message = "Out of credits. Next one in \(wait)" }
            return
        }
        // Only charge when a pack is actually dealt (e.g. "Mine" with no stickers stays free).
        if let pack = PackDealer.deal(from: person, in: modelContext) {
            credits.redeem()
            PackHaptics.impact(.soft)
            dealtTick += 1
            onDealt(pack)
            dismiss()
        } else {
            withAnimation(Theme.Motion.press) {
                message = "You haven't made any stickers yet. Snap something on the Make tab, then deal your own pack!"
            }
        }
    }
}

private struct RowPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(Theme.Motion.press, value: configuration.isPressed)
    }
}

#if DEBUG
#Preview {
    GetPackSheet()
        .modelContainer(PreviewContainer.container)
}
#endif

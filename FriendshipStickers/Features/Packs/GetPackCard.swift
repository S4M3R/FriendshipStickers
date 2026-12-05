import SwiftUI

/// "Get a new pack" card: costs 1 credit; when out of credits it shows the live countdown
/// to the next one (ticks once a second only then).
struct GetPackCard: View {
    var action: () -> Void
    private let credits = PackCredits.shared

    var body: some View {
        Button(action: action) {
            if credits.canRedeem {
                content(subtitle: "1 credit · pick who it's from", enabled: true)
            } else {
                TimelineView(.periodic(from: .now, by: 1)) { context in
                    let wait = credits.nextCreditDate(at: context.date)
                        .map { PackCredits.countdown(to: $0, from: context.date) } ?? "a bit"
                    content(subtitle: "Out of credits · next in \(wait)", enabled: credits.balance(at: context.date) > 0)
                }
            }
        }
        .buttonStyle(GetPackPressStyle())
        .accessibilityIdentifier("packs.getNew")
    }

    private func content(subtitle: String, enabled: Bool) -> some View {
        HStack(spacing: Theme.Space.m) {
            ZStack {
                Circle().fill(Theme.pinkMist).frame(width: 48, height: 48)
                Image("GetPackIcon")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 44, height: 44)
                    .saturation(enabled ? 1 : 0)
                    .opacity(enabled ? 1 : 0.55)
                    .accessibilityHidden(true)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text("Get a new pack")
                    .font(Theme.Fonts.headline)
                    .foregroundStyle(Theme.pinkInk)
                Text(subtitle)
                    .font(Theme.Fonts.caption)
                    .foregroundStyle(Theme.pinkInk.opacity(0.75))
                    .monospacedDigit()
            }
            Spacer(minLength: 0)
            Image(systemName: enabled ? "plus.circle.fill" : "clock.fill")
                .font(.system(size: 26, weight: .bold))
                .foregroundStyle(Theme.pinkInk)
        }
        .padding(Theme.Space.m)
        .background(RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous)
            .fill(enabled ? Theme.pink : Theme.pinkSoft))
        .overlay(RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous)
            .strokeBorder(Theme.stickerBorder.opacity(0.7), lineWidth: 2))
        .shadow(color: Theme.shadow, radius: 8, y: 5)
    }
}

private struct GetPackPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(Theme.Motion.press, value: configuration.isPressed)
    }
}
